import SideDeckProtocol

/// Built-in starter deck used when no saved deck file exists.
enum DefaultDeck {
    static func make() -> DeckFile {
        DeckFile(
            schemaVersion: 1,
            revision: 2,
            profiles: [
                DeckProfile(
                    id: "p1",
                    name: "Default",
                    pages: [
                        DeckPage(
                            id: "pg1",
                            buttons: [
                                DeckButton(
                                    id: "mute",
                                    slot: 0,
                                    label: "Mute",
                                    icon: DeckIcon(kind: "symbol", ref: "speaker.slash.fill"),
                                    color: "#2F6FED",
                                    actions: [DeckAction(type: "toggleMute")],
                                    onAppearance: DeckButtonAppearance(
                                        label: "Unmute",
                                        icon: DeckIcon(kind: "symbol", ref: "speaker.wave.2.fill"),
                                        color: "#2F6FED"
                                    )
                                ),
                                DeckButton(
                                    id: "textedit",
                                    slot: 1,
                                    label: "TextEdit",
                                    icon: DeckIcon(kind: "symbol", ref: "doc.text"),
                                    color: "#3D8B6E",
                                    actions: [DeckAction(type: "openApp", bundleId: "com.apple.TextEdit")]
                                ),
                                DeckButton(
                                    id: "website",
                                    slot: 2,
                                    label: "Apple",
                                    icon: DeckIcon(kind: "symbol", ref: "safari"),
                                    color: "#C47B2B",
                                    actions: [DeckAction(type: "openURL", url: "https://apple.com")]
                                ),
                                DeckButton(
                                    id: "portfolio",
                                    slot: 3,
                                    label: "My Portfolio",
                                    icon: DeckIcon(kind: "symbol", ref: "person.crop.square"),
                                    color: "#1F6F8B",
                                    actions: [DeckAction(type: "openURL", url: "https://kushalnandwani.vercel.app/")]
                                ),
                                DeckButton(
                                    id: "f13",
                                    slot: 4,
                                    label: "F13",
                                    icon: DeckIcon(kind: "symbol", ref: "keyboard"),
                                    color: "#6B5B95",
                                    actions: [DeckAction(type: "keystroke", keyCode: 105)]
                                )
                            ]
                        )
                    ]
                )
            ]
        )
    }
}
