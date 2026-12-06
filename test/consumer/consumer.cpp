//
// Dannan Libtorrent - libtorrent for the Stack
//
// Copyright (C) 2026 Tom Cully <mail@tomcully.com>
// Licensed under the GNU GPLv3 - see <https://www.gnu.org/licenses/gpl-3.0.html>
//
// Proves what a stack project relies on: it compiled against the packaged
// libtorrent and the stack's Boost (the static_asserts), it runs on the
// packaged library and not Debian's (the mapped path), and the two agree on
// the types they share: a session runs on loopback, a torrent made here is
// added and checked, and its status comes back with the info hashes it was
// given, which a Boost or libtorrent layout mismatch corrupts.

#include <boost/version.hpp>
#include <chrono>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <libtorrent/add_torrent_params.hpp>
#include <libtorrent/alert_types.hpp>
#include <libtorrent/create_torrent.hpp>
#include <libtorrent/session.hpp>
#include <libtorrent/settings_pack.hpp>
#include <libtorrent/torrent_info.hpp>
#include <libtorrent/torrent_status.hpp>
#include <libtorrent/version.hpp>
#include <sstream>
#include <string>
#include <vector>

static_assert(BOOST_VERSION == EXPECTED_BOOST_VERSION, "compiled against another Boost");
static_assert(LIBTORRENT_VERSION_NUM == EXPECTED_LIBTORRENT_VERSION, "compiled against another libtorrent");

namespace {

int fail(const std::string& what) {
  std::fprintf(stderr, "consumer: %s\n", what.c_str());
  return 1;
}

// The path the dynamic linker mapped libtorrent from, empty when none.
std::string mapped_library() {
  std::ifstream maps("/proc/self/maps");
  std::string line;
  while (std::getline(maps, line)) {
    const auto at = line.find('/');
    if (at != std::string::npos && line.find("libtorrent-rasterbar.so", at) != std::string::npos) return line.substr(at);
  }
  return {};
}

template <typename Alert>
Alert* wait_for(lt::session& session, std::chrono::seconds deadline) {
  const auto until = std::chrono::steady_clock::now() + deadline;
  while (std::chrono::steady_clock::now() < until) {
    session.wait_for_alert(std::chrono::milliseconds(200));
    std::vector<lt::alert*> alerts;
    session.pop_alerts(&alerts);
    for (lt::alert* a : alerts) {
      if (auto* wanted = lt::alert_cast<Alert>(a)) return wanted;
    }
  }
  return nullptr;
}

}  // namespace

int main() {
  const std::string library = mapped_library();
  if (library.rfind(EXPECTED_LIBRARY_DIR, 0) != 0) return fail("libtorrent mapped from '" + library + "', not " EXPECTED_LIBRARY_DIR);
  if (lt::version() != std::string(LIBTORRENT_VERSION)) return fail(std::string("the library reports ") + lt::version());

  const std::filesystem::path dir = std::filesystem::current_path() / "consumer-data";
  std::filesystem::remove_all(dir);
  std::filesystem::create_directories(dir);
  {
    std::ofstream payload(dir / "payload.bin", std::ios::binary);
    for (int i = 0; i < 64 * 1024; ++i) payload.put(static_cast<char>(i * 7));
  }

  lt::file_storage files;
  lt::add_files(files, (dir / "payload.bin").string());
  lt::create_torrent made(files, 16 * 1024);
  lt::set_piece_hashes(made, dir.string());
  std::vector<char> encoded;
  lt::bencode(std::back_inserter(encoded), made.generate());
  auto info = std::make_shared<lt::torrent_info>(encoded, lt::from_span);

  lt::settings_pack settings;
  settings.set_str(lt::settings_pack::listen_interfaces, "127.0.0.1:0");
  settings.set_bool(lt::settings_pack::enable_dht, false);
  settings.set_bool(lt::settings_pack::enable_lsd, false);
  settings.set_bool(lt::settings_pack::enable_upnp, false);
  settings.set_bool(lt::settings_pack::enable_natpmp, false);
  settings.set_int(lt::settings_pack::alert_mask, lt::alert_category::status | lt::alert_category::error);
  lt::session session{lt::session_params(settings)};
  if (wait_for<lt::listen_succeeded_alert>(session, std::chrono::seconds(10)) == nullptr) return fail("the session did not listen on loopback");

  lt::add_torrent_params params;
  params.ti = info;
  params.save_path = dir.string();
  lt::torrent_handle handle = session.add_torrent(params);
  if (wait_for<lt::torrent_finished_alert>(session, std::chrono::seconds(30)) == nullptr) return fail("the torrent was not checked as complete");

  const lt::torrent_status status = handle.status();
  if (status.info_hashes != info->info_hashes()) return fail("the status carries other info hashes than the torrent's");
  if (status.state != lt::torrent_status::seeding) return fail("the torrent is not seeding");

  std::ostringstream hash;
  hash << status.info_hashes.get_best();
  std::printf("consumer: libtorrent %s from %s, Boost %d, info hash %s\n", lt::version(), library.c_str(), BOOST_VERSION, hash.str().c_str());
  session.abort();
  std::filesystem::remove_all(dir);
  return 0;
}
