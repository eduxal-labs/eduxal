// The Windows half of flutter_timezone, without its fixed link to icu.dll. That file is part of Windows only from Windows 10 1903 on,
// and a program that is linked to it does not start at all where it is missing. Here it is looked up while the app runs, as is
// GetUserDefaultGeoName (Windows 10 1709). Where nothing answers, the caller gets an error and picks a zone with the same clock.

#include <windows.h>

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>

#include <cstdint>
#include <memory>
#include <string>
#include <utility>

namespace {

using ZoneForWindowsId = int32_t(__cdecl*)(const wchar_t*, int32_t, const char*, wchar_t*, int32_t, int*);
using GeoName = int(WINAPI*)(wchar_t*, int);

// Zone and region names are plain ASCII.
std::string Narrow(const wchar_t* text) {
  std::string out;
  for (; *text != L'\0'; ++text) out.push_back(static_cast<char>(*text));
  return out;
}

ZoneForWindowsId FindZoneForWindowsId() {
  // icu.dll from 1903 on; icuin.dll from 1703 on.
  for (const wchar_t* name : {L"icu.dll", L"icuin.dll"}) {
    HMODULE icu = ::LoadLibraryExW(name, nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32);
    if (icu == nullptr) continue;
    FARPROC found = ::GetProcAddress(icu, "ucal_getTimeZoneIDForWindowsID");
    if (found != nullptr) return reinterpret_cast<ZoneForWindowsId>(reinterpret_cast<void*>(found));
  }
  return nullptr;
}

std::string Region() {
  HMODULE kernel = ::GetModuleHandleW(L"kernel32.dll");
  FARPROC found = kernel == nullptr ? nullptr : ::GetProcAddress(kernel, "GetUserDefaultGeoName");
  if (found == nullptr) return "001";  // the world
  wchar_t name[16] = {};
  const int length = reinterpret_cast<GeoName>(reinterpret_cast<void*>(found))(name, 16);
  return length > 0 ? Narrow(name) : "001";
}

// The device's zone as an IANA name, or nothing.
std::string LocalZone() {
  DYNAMIC_TIME_ZONE_INFORMATION info = {};
  if (::GetDynamicTimeZoneInformation(&info) == TIME_ZONE_ID_INVALID) return "";
  static const ZoneForWindowsId zone_for = FindZoneForWindowsId();
  if (zone_for != nullptr) {
    wchar_t zone[128] = {};
    int status = 0;
    const int32_t length = zone_for(info.TimeZoneKeyName, -1, Region().c_str(), zone, 127, &status);
    if (status <= 0 && length > 0) return Narrow(zone);
  }
  const std::string name = Narrow(info.TimeZoneKeyName);
  if (name == "E. Africa Standard Time") return "Africa/Nairobi";
  if (name == "W. Central Africa Standard Time") return "Africa/Lagos";
  if (name == "South Africa Standard Time") return "Africa/Johannesburg";
  if (name == "Egypt Standard Time") return "Africa/Cairo";
  return "";
}

class TimezonePlugin : public flutter::Plugin {};

}  // namespace

extern "C" __declspec(dllexport) void FlutterTimezonePluginCApiRegisterWithRegistrar(FlutterDesktopPluginRegistrarRef ref) {
  auto* registrar = flutter::PluginRegistrarManager::GetInstance()->GetRegistrar<flutter::PluginRegistrarWindows>(ref);
  flutter::MethodChannel<flutter::EncodableValue> channel(registrar->messenger(), "flutter_timezone",
                                                          &flutter::StandardMethodCodec::GetInstance());
  channel.SetMethodCallHandler([](const flutter::MethodCall<flutter::EncodableValue>& call,
                                  std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
    if (call.method_name() != "getLocalTimezone") {
      result->NotImplemented();
      return;
    }
    const std::string zone = LocalZone();
    if (zone.empty()) {
      result->Error("unknown_zone", "Windows gave no time zone");
    } else {
      result->Success(flutter::EncodableValue(zone));
    }
  });
  registrar->AddPlugin(std::make_unique<TimezonePlugin>());
}
