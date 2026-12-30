pragma Singleton
import Quickshell
import Quickshell.Services.Mpris

// Picks the MPRIS player that is currently playing *music*. A playing player
// only counts if it has a known artist, isn't in ignoredPlayers, and - for
// browsers - the track has an album, which YouTube Music, Spotify Web etc.
// set but regular YouTube videos don't.
Singleton {
    id: root

    // Matched case-insensitively against the player's name, desktop entry and
    // D-Bus name (substring), e.g. "mpv" or "vlc".
    readonly property var ignoredPlayers: ["freetube"]
    readonly property var browsers: ["firefox", "librewolf", "zen", "chromium", "chrome", "brave", "vivaldi"]
    readonly property var unknownArtists: ["", "unknown", "unknown artist", "<unknown>"]

    // The player currently playing music, or null
    readonly property var player: Mpris.players.values.filter(p => p.isPlaying && isMusic(p))[0] ?? null
    readonly property bool playing: player !== null

    function matchesAny(player, names) {
        const ids = [player.identity, player.desktopEntry, player.dbusName].map(s => (s ?? "").toLowerCase());
        return names.some(name => ids.some(id => id.includes(name)));
    }

    function isMusic(player) {
        if (unknownArtists.includes((player.trackArtist ?? "").trim().toLowerCase()))
            return false;
        if (matchesAny(player, ignoredPlayers))
            return false;
        if (matchesAny(player, browsers))
            return (player.trackAlbum ?? "").trim() !== "";
        return true;
    }
}
