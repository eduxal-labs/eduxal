// A stand-in for Cloudflare Realtime's SFU on localhost:8796, with real WebRTC, so that the live classroom
// can be tried between copies of the app on one computer. Only what the engine uses:
// sessions/new, tracks/new (local and remote), renegotiate, tracks/close. Run with `go run .` and start the
// engine with SFU_URL=http://localhost:8796 (services school/scripts/dev-vars.sh).
package main

import (
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/pion/rtcp"
	"github.com/pion/webrtc/v4"
)

type track struct {
	Location  string `json:"location,omitempty"`
	Mid       string `json:"mid,omitempty"`
	TrackName string `json:"trackName,omitempty"`
	SessionID string `json:"sessionId,omitempty"`
	ErrorCode string `json:"errorCode,omitempty"`
}
type description struct {
	Type string `json:"type"`
	SDP  string `json:"sdp"`
}
type message struct {
	Tracks             []track      `json:"tracks,omitempty"`
	SessionDescription *description `json:"sessionDescription,omitempty"`
	Renegotiate        bool         `json:"requiresImmediateRenegotiation,omitempty"`
	SessionID          string       `json:"sessionId,omitempty"`
}

// source is one track a device sends, passed on to everyone who asked for it.
type source struct {
	mu     sync.Mutex
	remote *webrtc.TrackRemote
	pc     *webrtc.PeerConnection
	ready  chan struct{}
	outs   []*webrtc.TrackLocalStaticRTP
	closed bool
}
type session struct {
	pc      *webrtc.PeerConnection
	mu      sync.Mutex
	sources map[string]*source // by mid
	names   map[string]string  // name -> mid
}

var (
	mu       sync.Mutex
	sessions = map[string]*session{}
	api      *webrtc.API
)

func (s *session) source(mid string) *source {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.sources[mid] == nil {
		s.sources[mid] = &source{ready: make(chan struct{})}
	}
	return s.sources[mid]
}

func newSession() (string, error) {
	pc, err := api.NewPeerConnection(webrtc.Configuration{})
	if err != nil {
		return "", err
	}
	s := &session{pc: pc, sources: map[string]*source{}, names: map[string]string{}}
	mu.Lock()
	id := fmt.Sprintf("s%d", len(sessions)+1)
	sessions[id] = s
	mu.Unlock()
	pc.OnConnectionStateChange(func(c webrtc.PeerConnectionState) { log.Println(id, c) })
	pc.OnTrack(func(t *webrtc.TrackRemote, r *webrtc.RTPReceiver) {
		mid := ""
		for _, tr := range pc.GetTransceivers() {
			if tr.Receiver() == r {
				mid = tr.Mid()
			}
		}
		src := s.source(mid)
		src.remote, src.pc = t, pc
		close(src.ready)
		log.Println(id, "sends", t.Kind(), mid)
		for n := 0; ; n++ {
			p, _, err := t.ReadRTP()
			if err != nil {
				return
			}
			if n%500 == 0 {
				log.Println(id, mid, t.Kind(), "packets", n)
			}
			src.mu.Lock()
			if !src.closed {
				for _, o := range src.outs {
					_ = o.WriteRTP(p)
				}
			}
			src.mu.Unlock()
		}
	})
	return id, nil
}

func (s *session) local(m message) (*message, error) {
	if err := s.pc.SetRemoteDescription(webrtc.SessionDescription{Type: webrtc.SDPTypeOffer, SDP: m.SessionDescription.SDP}); err != nil {
		return nil, err
	}
	answer, err := s.pc.CreateAnswer(nil)
	if err != nil {
		return nil, err
	}
	done := webrtc.GatheringCompletePromise(s.pc)
	if err = s.pc.SetLocalDescription(answer); err != nil {
		return nil, err
	}
	<-done
	for _, t := range m.Tracks {
		s.names[t.TrackName] = t.Mid
	}
	return &message{Tracks: m.Tracks, SessionDescription: &description{"answer", s.pc.LocalDescription().SDP}}, nil
}

func (s *session) remote(m message) (*message, error) {
	out := &message{Renegotiate: true}
	var added []*webrtc.RTPTransceiver
	for _, t := range m.Tracks {
		mu.Lock()
		from := sessions[t.SessionID]
		mu.Unlock()
		mid, ok := "", false
		if from != nil {
			mid, ok = from.names[t.TrackName]
		}
		if !ok {
			t.ErrorCode = "not_found_track_error"
			out.Tracks = append(out.Tracks, t)
			added = append(added, nil)
			continue
		}
		src := from.source(mid)
		select {
		case <-src.ready:
		case <-time.After(5 * time.Second):
			t.ErrorCode = "empty_track_error"
			out.Tracks = append(out.Tracks, t)
			added = append(added, nil)
			continue
		}
		o, err := webrtc.NewTrackLocalStaticRTP(src.remote.Codec().RTPCodecCapability, t.TrackName, t.SessionID)
		if err != nil {
			return nil, err
		}
		tr, err := s.pc.AddTransceiverFromTrack(o, webrtc.RTPTransceiverInit{Direction: webrtc.RTPTransceiverDirectionSendonly})
		if err != nil {
			return nil, err
		}
		src.mu.Lock()
		src.outs = append(src.outs, o)
		src.mu.Unlock()
		go func() { // whoever watches asks for a whole picture; pass that on
			for {
				ps, _, err := tr.Sender().ReadRTCP()
				if err != nil {
					return
				}
				for _, p := range ps {
					switch p.(type) {
					case *rtcp.PictureLossIndication, *rtcp.FullIntraRequest:
						_ = src.pc.WriteRTCP([]rtcp.Packet{&rtcp.PictureLossIndication{MediaSSRC: uint32(src.remote.SSRC())}})
					}
				}
			}
		}()
		added = append(added, tr)
		out.Tracks = append(out.Tracks, t)
	}
	offer, err := s.pc.CreateOffer(nil)
	if err != nil {
		return nil, err
	}
	done := webrtc.GatheringCompletePromise(s.pc)
	if err = s.pc.SetLocalDescription(offer); err != nil {
		return nil, err
	}
	<-done
	for i, tr := range added {
		if tr != nil {
			out.Tracks[i].Mid = tr.Mid()
		}
	}
	out.SessionDescription = &description{"offer", s.pc.LocalDescription().SDP}
	return out, nil
}

func handle(w http.ResponseWriter, r *http.Request) {
	parts := strings.Split(strings.Trim(r.URL.Path, "/"), "/") // apps/{app}/sessions/{id}/…
	var m message
	_ = json.NewDecoder(r.Body).Decode(&m)
	reply := func(v any, err error) {
		w.Header().Set("content-type", "application/json")
		if err != nil {
			log.Println(r.URL.Path, err)
			w.WriteHeader(400)
			v = map[string]string{"errorCode": "failed", "errorDescription": err.Error()}
		}
		_ = json.NewEncoder(w).Encode(v)
	}
	if len(parts) < 4 {
		w.WriteHeader(404)
		return
	}
	if parts[3] == "new" {
		id, err := newSession()
		reply(message{SessionID: id}, err)
		return
	}
	mu.Lock()
	s := sessions[parts[3]]
	mu.Unlock()
	if s == nil {
		reply(nil, fmt.Errorf("no session %s", parts[3]))
		return
	}
	switch strings.Join(parts[4:], "/") {
	case "tracks/new":
		if m.SessionDescription != nil {
			reply(s.local(m))
		} else {
			reply(s.remote(m))
		}
	case "renegotiate":
		reply(message{}, s.pc.SetRemoteDescription(webrtc.SessionDescription{Type: webrtc.SDPTypeAnswer, SDP: m.SessionDescription.SDP}))
	case "tracks/close":
		s.mu.Lock()
		for _, t := range m.Tracks {
			if src := s.sources[t.Mid]; src != nil {
				src.mu.Lock()
				src.closed = true
				src.mu.Unlock()
			}
		}
		s.mu.Unlock()
		reply(message{Tracks: m.Tracks}, nil)
	default:
		w.WriteHeader(404)
	}
}

func main() {
	// ICE as Cloudflare does it: the server waits at a known address and learns the device's own
	se := webrtc.SettingEngine{}
	se.SetLite(true)
	se.SetNetworkTypes([]webrtc.NetworkType{webrtc.NetworkTypeUDP4})
	se.SetIncludeLoopbackCandidate(true)
	me := &webrtc.MediaEngine{}
	if err := me.RegisterDefaultCodecs(); err != nil {
		log.Fatal(err)
	}
	api = webrtc.NewAPI(webrtc.WithSettingEngine(se), webrtc.WithMediaEngine(me))
	log.Println("stand-in SFU on :8796")
	log.Fatal(http.ListenAndServe("localhost:8796", http.HandlerFunc(handle)))
}
