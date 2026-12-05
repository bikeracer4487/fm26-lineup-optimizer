import AppKit
import CoreText
import LineupAppCore
import LineupEngine
import SwiftUI

/// Every colour, typeface and measure the app draws with: the Tactics board of the visual direction
/// (docs/superpowers/specs/2026-11-13-fm27-app-visual-direction.md). Views take their look from here and nowhere
/// else, so a change to the direction is a change to this file.
public enum Theme {

    // MARK: Colour

    /// The direction's colours. Each has one value in light and dark appearance alike: the board is white whatever
    /// the system is set to.
    public enum Colour {
        /// The window behind the board.
        public static let wall = hex(0xDDE2E8)
        /// The board's aluminium frame.
        public static let frame = hex(0xB9C0CA)
        /// The board, and behind text on the pitch.
        public static let board = hex(0xFCFDFE)
        /// Text, rules, outlines, primary buttons.
        public static let ink = hex(0x1B1F27)
        /// Secondary text.
        public static let mutedInk = hex(0x5E6673)
        /// Lines between table rows.
        public static let faintRule = hex(0xDFE3E9)
        /// A meter's block that is not lit.
        public static let unlitBlock = hex(0xE3E7EC)
        /// The outline of a pill that is not selected.
        public static let pillOutline = hex(0xC9CFD8)
        /// The club's name, the selected thing, the one main action on a screen, values on the pitch.
        public static let markerBlue = hex(0x1F56C4)
        /// Pitch lines; good levels.
        public static let markerGreen = hex(0x2F8F5B)
        /// Marker green as text.
        public static let greenText = hex(0x1F6E44)
        /// Poor levels; a player who is out.
        public static let markerRed = hex(0xD43D3D)
        /// Marker red as text.
        public static let redText = hex(0xB42323)
        /// Middling levels; cautions.
        public static let markerAmber = hex(0xD99A1C)
        /// Marker amber as text.
        public static let amberText = hex(0x8A5A00)
        /// The goalkeeper's magnet, and its text.
        public static let magnetYellow = hex(0xF5C542)
        public static let magnetYellowText = hex(0x2A2000)
        /// Text on a magnet or a button filled with marker or ink.
        public static let onMarker = hex(0xFFFFFF)
        /// Inside a text field.
        public static let field = hex(0xFFFFFF)
        /// The magnet on a fixture's note that is not chosen.
        public static let idleMagnet = hex(0x9AA3AF)

        /// A magnet's colour and the colour of the letters on it, by the line the player is in. Midfield's magnet is
        /// the darker green the direction gives for green text: white letters on marker green measure 4.0 to 1, below
        /// the 4.5 to 1 a magnet's letters must meet; on this green they measure 6.2.
        public static func magnet(_ line: PitchLine) -> (fill: Color, text: Color) {
            switch line {
            case .goalkeeper: (magnetYellow, magnetYellowText)
            case .defence: (markerBlue, onMarker)
            case .midfield: (greenText, onMarker)
            case .attack: (markerRed, onMarker)
            }
        }

        /// The magnet on a squad's import card: the first team blue, the U21s green, the U18s yellow.
        public static func squad(_ squad: Squad) -> Color {
            switch squad {
            case .firstTeam: markerBlue
            case .u21: markerGreen
            case .u18: magnetYellow
            }
        }

        /// A factor's figure, by what it did to the value: green for raised, red for lowered, ink for unchanged.
        public static func factor(_ direction: ReasonDirection) -> Color {
            switch direction {
            case .raised: greenText
            case .lowered: redText
            case .unchanged: ink
            }
        }

        /// A stamp's text and outline: marker red or amber as text, ink, or muted ink.
        public static func stamp(_ tone: StampTone) -> Color {
            switch tone {
            case .red: redText
            case .amber: amberText
            case .ink: ink
            case .muted: mutedInk
            }
        }

        /// A reason's points: red against him, green for him, muted for none.
        public static func points(_ tone: PointsTone) -> Color {
            switch tone {
            case .red: redText
            case .green: greenText
            case .muted: mutedInk
            }
        }

        /// A meter's lit blocks, by level.
        public static func meter(_ level: MeterLevel) -> Color {
            switch level {
            case .good: markerGreen
            case .middling: markerAmber
            case .poor: markerRed
            }
        }

        /// The colour for an sRGB hex value.
        static func hex(_ value: UInt32) -> Color {
            let colour = HexColour(value)
            return Color(.sRGB, red: colour.redFraction, green: colour.greenFraction, blue: colour.blueFraction)
        }
    }

    /// A sticky note's paper and the colour of the writing on it.
    public struct NotePaper: Sendable {
        public let paper: Color
        public let text: Color
    }

    /// The four sticky notes.
    public enum Note {
        public static let blueGrey = NotePaper(paper: Colour.hex(0xDDE6F2), text: Colour.hex(0x1D2B40))
        public static let yellow = NotePaper(paper: Colour.hex(0xFFE27A), text: Colour.hex(0x3A2E00))
        public static let pink = NotePaper(paper: Colour.hex(0xFFD3DA), text: Colour.hex(0x4A0D18))
        public static let green = NotePaper(paper: Colour.hex(0xCFF0E0), text: Colour.hex(0x0E3B27))

        /// A fixture's note: blue-grey for low, yellow for medium, pink for high, green for sharpness.
        public static func fixture(_ importance: Importance) -> NotePaper {
            switch importance {
            case .low: blueGrey
            case .medium: yellow
            case .high: pink
            case .sharpness: green
            }
        }

        /// Today's date in the game.
        public static let today = yellow
        /// A notice, an import's summary, warnings.
        public static let warning = pink
    }

    // MARK: Type

    /// The direction's sizes.
    public enum TypeSize {
        public static let small: CGFloat = 12.5
        public static let caption: CGFloat = 13
        public static let body: CGFloat = 14
        public static let button: CGFloat = 15
        public static let noteHeading: CGFloat = 16
        public static let heading: CGFloat = 18
        public static let boardTitle: CGFloat = 24
        public static let title: CGFloat = 28
    }

    /// A weight on the faces' weight axis.
    public enum Weight: CGFloat, CaseIterable, Sendable {
        case regular = 400, medium = 500, semibold = 600, bold = 700, extraBold = 800
    }

    /// The two typefaces, shipped in the UI target's resources and registered for this process when first used.
    /// Both are variable fonts, so a weight is set on the weight axis of a font descriptor, here and nowhere else.
    public enum Typeface {
        /// Bricolage Grotesque (700 and 800) for titles, names and the figures a panel is about; Figtree (400 to
        /// 800) for everything else, with tabular digits.
        public enum Face: String, CaseIterable, Sendable {
            case display = "Bricolage Grotesque"
            case text = "Figtree"

            /// The face's file in the resources' Fonts folder.
            var fileName: String {
                switch self {
                case .display: "BricolageGrotesque.ttf"
                case .text: "Figtree.ttf"
                }
            }
        }

        /// Titles, players' names, headings on notes and the figures that are the point of a panel.
        public static func display(_ size: CGFloat, weight: Weight = .extraBold) -> Font {
            font(.display, size: size, weight: weight)
        }

        /// Everything else, every number in a table among it.
        public static func text(_ size: CGFloat = TypeSize.body, weight: Weight = .regular) -> Font {
            font(.text, size: size, weight: weight)
        }

        /// The face at the size and weight, or the system typeface at that weight when the face is not loaded.
        public static func font(_ face: Face, size: CGFloat, weight: Weight) -> Font {
            guard isLoaded(face) else {
                return .system(size: size, weight: systemWeight(weight)).monospacedDigit()
            }
            return Font(ctFont(face, size: size, weight: weight))
        }

        /// The face as a Core Text font: the weight axis set to `weight`; for Bricolage Grotesque the optical size
        /// axis set to the size, within its range, as a browser sets it; for Figtree, tabular digits.
        public static func ctFont(_ face: Face, size: CGFloat, weight: Weight) -> CTFont {
            var variation: [NSNumber: NSNumber] = [NSNumber(value: Axis.weight): NSNumber(value: Double(weight.rawValue))]
            var attributes: [CFString: Any] = [kCTFontFamilyNameAttribute: face.rawValue]
            switch face {
            case .display:
                variation[NSNumber(value: Axis.opticalSize)] = NSNumber(value: Double(min(max(size, Axis.opticalSizeRange.lowerBound),
                                                                                        Axis.opticalSizeRange.upperBound)))
            case .text:
                attributes[kCTFontFeatureSettingsAttribute] = [[kCTFontOpenTypeFeatureTag: "tnum",
                                                                kCTFontOpenTypeFeatureValue: 1]]
            }
            attributes[kCTFontVariationAttribute] = variation
            return CTFontCreateWithFontDescriptor(CTFontDescriptorCreateWithAttributes(attributes as CFDictionary), size, nil)
        }

        /// The variation axes the faces are drawn with, by their four-letter tags.
        enum Axis {
            static let weight: UInt32 = 0x7767_6874        // 'wght'
            static let opticalSize: UInt32 = 0x6F70_737A   // 'opsz'
            /// Bricolage Grotesque's optical sizes.
            static let opticalSizeRange: ClosedRange<CGFloat> = 12...96
        }

        /// The faces that could not be loaded, in the order above; registering them the first time this is read.
        public static var missingFaces: [Face] {
            Face.allCases.filter { !registered.contains($0) }
        }

        public static func isLoaded(_ face: Face) -> Bool {
            registered.contains(face)
        }

        /// The folder the faces' files are read from: inside the app's resources when the app is bundled.
        public static var folder: URL? {
            Bundle.module.resourceURL?.appendingPathComponent("Fonts", isDirectory: true)
        }

        /// Registers each face's file for this process, once, and keeps those Core Text then finds by name.
        static let registered: Set<Face> = {
            var loaded: Set<Face> = []
            for face in Face.allCases {
                guard let url = Typeface.folder?.appendingPathComponent(face.fileName),
                      FileManager.default.fileExists(atPath: url.path) else { continue }
                // An error here is usually that the face is registered already; the check below decides.
                _ = CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
                let probe = CTFontCreateWithFontDescriptor(
                    CTFontDescriptorCreateWithAttributes([kCTFontFamilyNameAttribute: face.rawValue] as CFDictionary),
                    TypeSize.body, nil)
                if CTFontCopyFamilyName(probe) as String == face.rawValue {
                    loaded.insert(face)
                }
            }
            return loaded
        }()

        static func systemWeight(_ weight: Weight) -> Font.Weight {
            switch weight {
            case .regular: .regular
            case .medium: .medium
            case .semibold: .semibold
            case .bold: .bold
            case .extraBold: .heavy
            }
        }
    }

    // MARK: Space

    /// The spacing scale, in points.
    public enum Spacing {
        public static let xxs: CGFloat = 2
        public static let xs: CGFloat = 4
        public static let s: CGFloat = 8
        public static let m: CGFloat = 12
        public static let l: CGFloat = 16
        public static let xl: CGFloat = 24
    }

    // MARK: The board

    /// The wall, the frame and the board inside it.
    public enum Board {
        /// The wall showing around the frame.
        public static let wallMargin: CGFloat = 16
        public static let frameWidth: CGFloat = 8
        public static let cornerRadius: CGFloat = 14
        /// The window's buttons sit on the wall above the frame, in this much room.
        public static let titleBarClearance: CGFloat = 28
        /// Inside the frame, round what is written on the board.
        public static let topInset: CGFloat = 18
        public static let sideInset: CGFloat = 24
        public static let bottomInset: CGFloat = 16
        /// Between the top row, the notices and the screen.
        public static let rowGap: CGFloat = 14
        /// Between the club's name, the pills and the date.
        public static let topRowGap: CGFloat = 28
        /// The least height of the top row.
        public static let topRowHeight: CGFloat = 52
    }

    /// The club's name with its hand-drawn underline.
    public enum Underline {
        public static let thickness: CGFloat = 5
        public static let cornerRadius: CGFloat = 3
        public static let tilt: Double = -1.2
        public static let gap: CGFloat = 3
    }

    /// The screens as pills across the top, and the same pills elsewhere.
    public enum Pill {
        public static let height: CGFloat = 40
        public static let horizontalPadding: CGFloat = 16
        public static let lineWidth: CGFloat = 2
        public static let gap: CGFloat = 6
    }

    /// The chosen area's tabs, under the top row: larger than a screen's own tabs (`Tab`), in the display face.
    public enum AreaTabs {
        public static let gap: CGFloat = 28
        public static let lineGap: CGFloat = 6
        public static let underline: CGFloat = 4
        public static let underlineGap: CGFloat = 3
    }

    /// Buttons: primary is ink, secondary an ink outline, the main action marker blue.
    public enum Button {
        public static let height: CGFloat = 36
        public static let horizontalPadding: CGFloat = 14
        public static let cornerRadius: CGFloat = 8
        public static let lineWidth: CGFloat = 2
        /// The one main action on a screen is a little larger.
        public static let mainHeight: CGFloat = 42
        public static let mainHorizontalPadding: CGFloat = 18
        /// Pressed or disabled, a button shows at these opacities.
        public static let pressedOpacity: Double = 0.75
        public static let disabledOpacity: Double = 0.4
    }

    /// Tabs written on the board: the chosen one underlined in marker blue.
    public enum Tab {
        public static let height: CGFloat = 32
        public static let horizontalPadding: CGFloat = 12
        public static let underline: CGFloat = 4
        public static let gap: CGFloat = 6
    }

    /// Text fields: white with an ink outline.
    public enum Field {
        public static let height: CGFloat = 34
        public static let horizontalPadding: CGFloat = 10
        public static let cornerRadius: CGFloat = 8
        public static let lineWidth: CGFloat = 2
    }

    /// A magnet: a circle with a short hard shadow below.
    public enum Magnet {
        /// On a pitch.
        public static let diameter: CGFloat = 44
        public static let shadowOffset: CGFloat = 3
        public static let shadowOpacity: Double = 0.28
        /// The ring round the selected magnet, and the space between them.
        public static let ringWidth: CGFloat = 3
        public static let ringGap: CGFloat = 2
        /// Before a position in a table.
        public static let tableDiameter: CGFloat = 14
        public static let tableShadowOffset: CGFloat = 1
        public static let tableShadowOpacity: Double = 0.3
        /// At the top of a fixture's note, and of an import's card.
        public static let noteDiameter: CGFloat = 16
        public static let cardDiameter: CGFloat = 18
        public static let pinShadowOffset: CGFloat = 2
        public static let pinShadowOpacity: Double = 0.25
        /// An empty slot: a dashed circle.
        public static let emptyDash: [CGFloat] = [4, 3]
        public static let emptyLineWidth: CGFloat = 2
    }

    /// A sticky note: flat paper with a short hard shadow.
    public enum Sticky {
        public static let shadowOffset: CGFloat = 2
        public static let shadowOpacity: Double = 0.18
        public static let horizontalPadding: CGFloat = 12
        public static let verticalPadding: CGFloat = 10
        /// The chosen fixture's note has a blue foot this deep.
        public static let footHeight: CGFloat = 5
        /// The yellow note with the date leans this way.
        public static let todayTilt: Double = 1.5
        /// A note with an import's summary or with warnings leans this way, and is this wide beside the cards.
        public static let warningTilt: Double = -1.3
        public static let summaryWidth: CGFloat = 264
        /// A notice's note is no wider than this.
        public static let noticeMaximumWidth: CGFloat = 640
    }

    /// Cards on the board: an ink outline, no fill, no shadow.
    public enum Card {
        public static let lineWidth: CGFloat = 2
        public static let cornerRadius: CGFloat = 10
        public static let smallCornerRadius: CGFloat = 8
        public static let padding: CGFloat = 14
        /// The least width of an import's card.
        public static let importMinimumWidth: CGFloat = 120
    }

    /// Tables written on the board.
    public enum Table {
        public static let headingRule: CGFloat = 3
        public static let rowRule: CGFloat = 1
        public static let rowHeight: CGFloat = 42
        public static let headingHeight: CGFloat = 34
        /// The most lines a cell's words wrap to.
        public static let wrappedLines = 2
        /// The space before a column that follows a number.
        public static let columnLead: CGFloat = 18
    }

    /// Condition and sharpness as five blocks.
    public enum Meter {
        public static let blockWidth: CGFloat = 12
        public static let blockHeight: CGFloat = 14
        public static let blockCornerRadius: CGFloat = 2
        public static let blockGap: CGFloat = 3
    }

    /// A status stamped beside a player.
    public enum Stamp {
        public static let lineWidth: CGFloat = 2
        public static let tilt: Double = -1.5
        public static let horizontalPadding: CGFloat = 10
        public static let verticalPadding: CGFloat = 1
        /// Round at the ends: half the stamp's height, or more, which draws the same.
        public static let cornerRadius: CGFloat = 9
    }

    /// A rule across the board, as under a table's headings or over "Left out".
    public enum Rule {
        public static let heavy: CGFloat = 3
    }

    // MARK: Layout

    public enum Layout {
        /// The widest a block of sentences runs before it wraps.
        public static let readingWidth: CGFloat = 560
        /// The smallest window the screens are laid out for: small enough to sit beside the game.
        public static let minimumWindow = CGSize(width: 760, height: 560)
        /// The window's size when the app opens, and the size of the pictures.
        public static let defaultWindow = CGSize(width: 1200, height: 800)
        /// What the wall, the frame and the board's insets take from the window's width before a screen has it.
        public static let boardChromeWidth: CGFloat = 2 * (Board.wallMargin + Board.frameWidth + Board.sideInset)
        /// Below this window width, Match Selection puts the detail under the pitch and Tactics stacks its two pitches.
        public static let narrowWindowWidth: CGFloat = 1000
        /// `narrowWindowWidth` as a screen on the board measures it.
        public static let narrowScreenWidth: CGFloat = narrowWindowWidth - boardChromeWidth
        /// Below this screen height, Match Selection and Tactics scroll, their pitches sized by their width.
        public static let shortScreenHeight: CGFloat = 520
        /// The least height a table keeps, so the text above it cannot squeeze it away.
        public static let tableMinimumHeight: CGFloat = 160
        /// The field for a tactic's name.
        public static let nameFieldWidth: CGFloat = 240
        /// The search field above the squad table.
        public static let searchFieldWidth: CGFloat = 210
        /// The height of a row of controls, kept whether it holds menus or a sentence, so what is below it stays put.
        public static let controlRowHeight: CGFloat = 36
        /// The fixture editor's card: wide enough for the opponent's strength menu with "Paste their squad" beside it,
        /// their label not cut short.
        public static let fixtureEditorWidth: CGFloat = 520
        /// The picture of the fixture editor on its own.
        public static let fixtureEditorPicture = CGSize(width: 600, height: 440)
        /// The picture of the fixture editor with a suggestion, its reasons and "Use it", or with a pasted squad's
        /// reading or refusal.
        public static let fixtureEditorSuggestionPicture = CGSize(width: 600, height: 620)
        /// The picture of a mentoring editor on its own: the editor and the board round it.
        public static let mentoringEditorPicture = CGSize(width: 740, height: 660)
        /// The picture of the two typefaces at each weight.
        public static let typeSpecimenPicture = CGSize(width: 760, height: 640)
        /// The widest a setting's control runs, so a slider is not stretched across a wide window.
        public static let settingControlWidth: CGFloat = 360
        /// The field for the club's name or the path to FMRTE's settings file.
        public static let settingFieldWidth: CGFloat = 440
        /// The column of settings' names.
        public static let settingNameWidth: CGFloat = 220
    }

    // MARK: Pitch

    /// How a pitch is drawn on the board: white, in three-point green marker, with magnets on it.
    public enum Pitch {
        public static let lineWidth: CGFloat = 3
        public static let cornerRadius: CGFloat = 8
        /// The penalty areas' corners away from the goal line.
        public static let boxCornerRadius: CGFloat = 6
        /// The pitch's width to its height: a little taller than wide, so six rows of magnets with names beneath fit
        /// and a long surname has a fifth of the width.
        public static let aspectRatio: CGFloat = 500.0 / 536.0
        /// The Tactics editor's pitch: wider for its shape, so each of its five columns has room for a role's name
        /// beneath its magnet.
        public static let editorAspectRatio: CGFloat = 1.15
        /// The editor's magnets, a little smaller than a team sheet's, as its pitches show all 24 slots.
        public static let editorMagnetDiameter: CGFloat = 36
        /// The least width a pitch keeps, so two side by side stay legible; its height follows from `aspectRatio`.
        public static let minimumWidth: CGFloat = 300
        /// The widest a pitch is drawn when the screen scrolls, so it is not taller than a window.
        public static let scrollingMaximumWidth: CGFloat = 480
        /// The space between neighbouring slots.
        public static let slotGap: CGFloat = 2
        /// How far the outer columns sit in from the touchlines: past the line and a little more, so a label as wide
        /// as its cell stays inside the pitch.
        public static let sideInset: CGFloat = 6
        /// A row of the pitch with nobody in it takes this share of a full row's height.
        public static let emptyRowWeight: CGFloat = 0.3

        /// The markings as fractions of the pitch, as drawn on the board.
        public enum Markings {
            public static let penaltyAreaWidth: CGFloat = 246.0 / 500.0
            public static let penaltyAreaDepth: CGFloat = 82.0 / 536.0
            /// The centre circle's diameter, as a fraction of the pitch's width.
            public static let circleDiameter: CGFloat = 102.0 / 500.0
        }

        /// The letters on a magnet, the surname and value beneath, and a role name beneath a tactic's slot.
        public static let initialsSize: CGFloat = TypeSize.button
        public static let slotCodeSize: CGFloat = TypeSize.caption
        public static let nameSize: CGFloat = TypeSize.body
        public static let valueSize: CGFloat = TypeSize.caption
        public static let roleSize: CGFloat = TypeSize.small
        /// The padding round words beneath a magnet, on the board's white.
        public static let labelPadding: CGFloat = 2
        /// How far a surname or role may shrink when it cannot fit its cell at its size; at the sizes drawn, none does.
        public static let labelMinimumScale: CGFloat = 0.8
        /// The most lines a role name takes under its slot.
        public static let roleNameLines = 2
        /// The letters in an empty slot's circle may shrink this far to fit inside it.
        public static let emptySlotMinimumScale: CGFloat = 0.5
        /// The marks beside a magnet: a pin, a caution, a youth squad.
        public static let markSize: CGFloat = 11
        public static let youthMarkCornerRadius: CGFloat = 3
        public static let youthMarkPadding: CGFloat = 3
    }

    // MARK: Match Selection

    public enum Match {
        /// The detail beside the pitch, and under it on a narrow screen.
        public static let detailMinimumWidth: CGFloat = 380
        public static let stackedDetailWidth: CGFloat = 560
        /// The space between the pitch and the detail.
        public static let pitchGap: CGFloat = 22
        /// A fixture's sticky note.
        public static let noteHeight: CGFloat = 76
        /// Five notes of this width fit the smallest window's board, their words wrapping.
        public static let noteMinimumWidth: CGFloat = 118
        /// The widest a note grows, so one or two fixtures are notes, not banners.
        public static let noteMaximumWidth: CGFloat = 240
        public static let noteGap: CGFloat = 10
        public static let notePadding: CGFloat = 10
        /// Room above the notes for their magnets and their tilt.
        public static let notesTopPadding: CGFloat = 8
        /// The line beside the button that confirms a lineup, saying what confirming does.
        public static let confirmExplanationWidth: CGFloat = 200
        /// The value in its hand-drawn ring.
        public static let ringLineWidth: CGFloat = 3
        public static let ringTilt: Double = -3
        public static let ringPadding = CGSize(width: 18, height: 8)
        /// The plus or minus before a reason.
        public static let signDiameter: CGFloat = 20
        /// The dot before a reason that neither raised nor lowered the value.
        public static let neutralDotDiameter: CGFloat = 6
        /// The four figures' cards.
        public static let figureGap: CGFloat = 10
        public static let figureLabelLines = 2
        /// The starts grid's columns.
        public static let startsNameWidth: CGFloat = 190
        public static let startsCellWidth: CGFloat = 96
        public static let startsCountWidth: CGFloat = 56
        /// The candidate picker, as a popover or drawn on its own.
        public static let pickerSize = CGSize(width: 500, height: 540)
        /// Each of the picker's two columns of figures, under a heading that wraps to two lines.
        public static let pickerFigureColumn: CGFloat = 84
        public static let pickerHeadingLines = 2
    }

    // MARK: Elevens

    public enum Elevens {
        /// The columns of the lists beside the pitch: a rating, the familiarity in each phase under a heading that
        /// wraps to two lines, and the cover tick.
        public static let abilityColumn: CGFloat = 48
        public static let ratingColumn: CGFloat = 64
        public static let familiarityColumn: CGFloat = 132
        public static let coverColumn: CGFloat = 56
        /// The most lines a name in a list wraps to, so a long name is never cut short.
        public static let nameLines = 2
        /// The cover count on a slot's magnet in Depth.
        public static let coverCountSize: CGFloat = TypeSize.boardTitle
        /// The red ring round a thin slot's magnet sits this far out; the ink ring of the chosen slot outside it.
        public static let thinRingOffset: CGFloat = Magnet.ringWidth + Magnet.ringGap
        public static let chosenRingOffset: CGFloat = 2 * (Magnet.ringWidth + Magnet.ringGap)
        /// The sticky note naming the thin slots is no wider than this.
        public static let thinCoverNoteMaximumWidth: CGFloat = 360
    }

    // MARK: Rest

    public enum Rest {
        /// The stamp's room before a name, the width of the widest level's stamp, so the names line up.
        public static let stampWidth: CGFloat = 72
        /// The name's column; a longer name wraps to a second line.
        public static let nameWidth: CGFloat = 250
        /// The figures' columns, the same in every block so they line up down the screen. Jadedness has room for its
        /// sentence; the limit's notes under it wrap.
        public static let jadednessColumn: CGFloat = 230
        public static let conditionColumn: CGFloat = 130
        public static let startsColumn: CGFloat = 110
        /// The most lines a name wraps to.
        public static let nameLines = 2
        /// Brings the sentence saying when he is clear down to the figures, under their labels.
        public static let clearTopPadding: CGFloat = TypeSize.small + Spacing.xs + Spacing.xxs
        /// Brings a player's trend lines in line with his reasons' sentences, past the reasons' sign.
        public static let trendIndent: CGFloat = Match.signDiameter + Spacing.m - Spacing.xxs
        /// The trend lines, the squads' lines and the foot note are no wider than this, so they read as sentences on a
        /// wide window.
        public static let trendLinesWidth: CGFloat = 760
        /// The space above the foot note.
        public static let footGap: CGFloat = 28
    }

    // MARK: Training

    public enum Training {
        /// The space between the screen's four parts.
        public static let partGap: CGFloat = 32
        /// The parts are no wider than this, so each card's and row's buttons stay near its words on a wide window.
        public static let columnMaximumWidth: CGFloat = 940
        /// The name's column in a row under way or turned down; a longer name wraps to a second line.
        public static let nameWidth: CGFloat = 250
        /// The most lines a name wraps to.
        public static let nameLines = 2
        /// The track from 1 to 20: its bar, the marks for where he started and where he is now, and the solid line.
        public static let trackWidth: CGFloat = 300
        public static let trackHeight: CGFloat = 8
        public static let trackMark: CGFloat = 16
        public static let trackMarkLine: CGFloat = 2.5
        public static let solidLineWidth: CGFloat = 3
        public static let solidLineHeight: CGFloat = 26
        /// The marks in the key under the track.
        public static let keyMark: CGFloat = 12
        public static let keySolidHeight: CGFloat = 14
        /// The table of every player on the Retraining tab: the name's column, a figure's cell, and the cell's corners.
        public static let tableNameWidth: CGFloat = 200
        public static let tableCellWidth: CGFloat = 62
        public static let tableCellHeight: CGFloat = 44
        public static let tableCellGap: CGFloat = 6
        public static let tableCellCornerRadius: CGFloat = 8
        public static let tableCellOutline: CGFloat = 1.5
        /// The Individual tab's columns: a player's name and age, his slot's token, the focus and each of the two roles,
        /// room for "Splitting Outlet Attacking Midfielder" on two lines.
        public static let individualNameWidth: CGFloat = 200
        public static let individualSlotWidth: CGFloat = 66
        public static let individualFocusWidth: CGFloat = 150
        public static let individualRoleWidth: CGFloat = 200
        public static let individualColumnGap: CGFloat = 16
        /// The slot, the focus and the two roles with the gaps between them: the width a row's notes run to.
        public static let individualSettingsWidth: CGFloat = individualSlotWidth + individualFocusWidth
            + 2 * individualRoleWidth + 3 * individualColumnGap
        /// The Set button at the end of a row.
        public static let individualSetWidth: CGFloat = 60
        /// The tab's parts are no wider than its six columns and the gaps between them.
        public static let individualMaximumWidth: CGFloat = individualNameWidth + individualSlotWidth + individualFocusWidth
            + 2 * individualRoleWidth + individualSetWidth + 5 * individualColumnGap
        /// A setting's label before it in a narrow window, room for the longest: "Out of Possession role".
        public static let individualLabelWidth: CGFloat = 160
    }

    // MARK: Mentoring

    public enum Mentoring {
        /// The column an arrow's two names take on a group's card and in the arrows sheet, and a member's name and age
        /// on a recorded group's card: room for the longest pair in the sample squads on one line, "Fernando Forestieri
        /// → Ludwig Francillette"; a longer pair wraps, never cut.
        public static let arrowTitleWidth: CGFloat = 290
        /// The column an arrow's strength and whether it was read take on a card, room for the longest:
        /// "Significant · expected, not read".
        public static let arrowStrengthWidth: CGFloat = 215
        /// The least what an arrow gives keeps beside its strength; below it, it goes under the strength. Every card is
        /// as wide as the next, so the columns are the same on every card.
        public static let arrowDetailMinimum: CGFloat = 220
        /// The most lines a name wraps to.
        public static let nameLines = 2
        /// The note saying the hierarchy is old, or that the advice needs it, is no wider than this.
        public static let noteMaximumWidth: CGFloat = Layout.readingWidth
        /// The pink band across the top of a card whose group is doing harm or has stopped working.
        public static let stateNote = Note.warning
        /// The hierarchy editor, the group editor and the arrows sheet, each a sheet over the Training screen: no
        /// taller than the smallest window, their rows scrolling.
        public static let editorSize = CGSize(width: 640, height: 540)
        /// A player's name and age in an editor's row; a longer name wraps to a second line.
        public static let editorNameWidth: CGFloat = 230
        /// Each menu's column in the hierarchy editor, room for the longest choice: "Highly Influential".
        public static let editorMenuWidth: CGFloat = 170
        /// The box ticked for a member in the group editor.
        public static let tickBox: CGFloat = 20
        public static let tickBoxCornerRadius: CGFloat = 5
    }

    // MARK: Player Removal

    public enum Removal {
        /// The disclosure mark at a row's start.
        public static let disclosureColumn: CGFloat = 22
        /// The level's stamp, room for the widest level's.
        public static let stampColumn: CGFloat = 86
        /// The action, room for "Keep and play" on one line with a gap before the name; the longest, "Keep and
        /// develop" and "Loan for matches", wrap to a second.
        public static let actionColumn: CGFloat = 112
        /// The least the name keeps on a wide board; it takes what the other columns leave, and a longer name wraps to a
        /// second line. On a narrow board the player's facts go under it on one line.
        public static let nameColumn: CGFloat = 200
        public static let squadColumn: CGFloat = 84
        public static let ageColumn: CGFloat = 40
        /// Current ability and potential ability, each: room for three figures.
        public static let abilityColumn: CGFloat = 44
        /// The salary by the year, room for "$1,234,567".
        public static let salaryColumn: CGFloat = 112
        /// When the contract ends, after the table's lead: room for "30 Sep 2030" and "28 months left".
        public static let contractColumn: CGFloat = 132
        public static let scoreColumn: CGFloat = 60
        /// From this board width the player's facts have columns of their own.
        public static let wideTableWidth: CGFloat = disclosureColumn + stampColumn + actionColumn + nameColumn
            + squadColumn + ageColumn + 2 * abilityColumn + salaryColumn + contractColumn + scoreColumn
        /// The most lines a name wraps to.
        public static let nameLines = 2
        /// The points before each reason, right-aligned so the figures line up.
        public static let pointsColumn: CGFloat = 44
        /// The verdict's stamp before a loanee's name, room for the longest: "Keep to the end".
        public static let verdictColumn: CGFloat = 136
        /// The space above each part under the table: "Young players" and "Loans to the club".
        public static let partGap: CGFloat = 32
        /// How far a young player's lines sit in from his name, so they read as his.
        public static let youngLinesIndent: CGFloat = 16
        /// The widest a young player's lines run before they wrap, so a sentence stays readable on a wide board.
        public static let youngLinesWidth: CGFloat = 720
        /// The least room kept between a young player's name and his action.
        public static let youngActionGap: CGFloat = 24
    }

    // MARK: Scouting

    public enum Scouting {
        /// The space between the tabs' parts: the going line, the two lists of needs, the fine slots, and the parts of
        /// the candidates' list.
        public static let partGap: CGFloat = 32
        /// The tabs are no wider than this, so a sentence stays near its slot or its name on a wide window.
        public static let columnMaximumWidth: CGFloat = 940
        /// A slot's token before its need's lines: the magnet and "AM C", with room after it.
        public static let tokenColumn: CGFloat = 76
        /// Between the fine slots' tokens.
        public static let fineTokenGap: CGFloat = 20
        /// The disclosure mark before a candidate's name; his lines sit in from it, under his name.
        public static let disclosureColumn: CGFloat = Removal.disclosureColumn
        /// "Today", "Later" and "Other slots" before a candidate's lines, room for the longest.
        public static let labelColumn: CGFloat = 84
        /// The most lines a candidate's name wraps to.
        public static let nameLines = 2
    }

    // MARK: Offers

    /// The Offers screen: each marked player's block, his deal cards, and the sheet a round is recorded in.
    public enum Offers {
        /// The space between the screen's parts: the two lists of players, what the offers have shown, earlier offers.
        public static let partGap: CGFloat = 32
        /// Between one player's block and the next.
        public static let blockGap: CGFloat = 28
        /// The screen is no wider than this, so a suggestion's buttons stay near its words on a wide window.
        public static let columnMaximumWidth: CGFloat = 940
        /// How far a player's parts sit in from his name, so they read as his.
        public static let partIndent: CGFloat = 16
        /// The most lines a player's name wraps to.
        public static let nameLines = 2
        /// His value, and each of a club's figures: room for ten digits with their commas, "1,234,567,890", since a
        /// wage budget is typed for a year.
        public static let amountFieldWidth: CGFloat = 148
        /// The club's name in his "To a club" row.
        public static let clubFieldWidth: CGFloat = 220
        /// Between one club figure, with its label, and the next on their row.
        public static let figureGap: CGFloat = 20
        /// A deal's card: room for a round's sentence at the reading width and the card's padding, so its "Delete"
        /// stays near its heading on a wide window.
        public static let cardMaximumWidth: CGFloat = 640
        /// The engine's sentence under the sale-or-loan control when only a sale can be worked out: a few short lines.
        public static let kindNoteWidth: CGFloat = 300
        /// The sheet a round is recorded in: as wide as the fixture editor, its fields in a column after their labels.
        public static let editorWidth: CGFloat = Layout.fixtureEditorWidth
        public static let editorFieldWidth: CGFloat = 140
        /// The picture of the sheet on its own: the sheet and the board round it.
        public static let editorPicture = CGSize(width: 600, height: 520)
    }

    // MARK: Contracts

    /// The Contracts screen: the club's three figures, the three lists (to renew, not recommended, not being renewed)
    /// and each player's row.
    public enum Contracts {
        /// The space between the screen's parts: the club's figures, the list, those not recommended for renewal,
        /// those not being renewed and the evidence note.
        public static let partGap: CGFloat = Offers.partGap
        /// The screen is no wider than this, so a row's button stays near its name on a wide window.
        public static let columnMaximumWidth: CGFloat = Offers.columnMaximumWidth
        /// How far a player's lines sit in from his name, so they read as his.
        public static let rowIndent: CGFloat = Offers.partIndent
        /// The most lines a player's name wraps to.
        public static let nameLines = 2
        /// Between one club figure, with its label, and the next on their row.
        public static let figureGap: CGFloat = Offers.figureGap
    }

    // MARK: Loans

    public enum Loans {
        /// The space between the tab's sections.
        public static let partGap: CGFloat = Offers.partGap
        /// The tab is no wider than this, so a row's lines stay near its name on a wide window.
        public static let columnMaximumWidth: CGFloat = Offers.columnMaximumWidth
        /// How far a row's lines sit in from its title, so they read as its.
        public static let rowIndent: CGFloat = Offers.partIndent
        /// The full games field: room for "60.0".
        public static let fieldWidth: CGFloat = Offers.amountFieldWidth
        /// A league menu: room for the longest league's name.
        public static let menuWidth: CGFloat = 230
    }

    // MARK: League

    /// The League screen: the three numbers, and the table's columns and rules.
    public enum League {
        /// A number field for the format: three digits fit.
        public static let numberFieldWidth: CGFloat = 56
        /// The table's columns: the place, then each number, the goal difference and the points a little wider.
        public static let placeColumn: CGFloat = 40
        public static let teamMinimum: CGFloat = 150
        public static let numberColumn: CGFloat = 44
        public static let goalDifferenceColumn: CGFloat = 56
        public static let pointsColumn: CGFloat = 52
        /// The mark on a side within the margin of the club, in its own narrow column.
        public static let markColumn: CGFloat = 28
        public static let markDiameter: CGFloat = 8
        /// A row is shorter than the Fixtures table's: it holds one line of figures.
        public static let rowHeight: CGFloat = 34
        /// The weight of the line drawn across the table at a place that counts, and the room its name takes.
        public static let lineWeight: CGFloat = 2
        public static let lineGap: CGFloat = Spacing.s
        /// The club's own row stands on this much of marker blue.
        public static let ownRowOpacity: Double = 0.1
    }

    // MARK: Columns

    /// Column widths for the tables on the board. The name and status columns share what a wider window gives.
    public enum Column {
        public static let nameMinimum: CGFloat = 160
        public static let squad: CGFloat = 84
        public static let age: CGFloat = 40
        public static let position: CGFloat = 118
        public static let ability: CGFloat = 178
        public static let meter: CGFloat = 128
        public static let jadedness: CGFloat = 80
        public static let statusMinimum: CGFloat = 140

        /// The fixtures table: with Edit and Delete beside the rest it needs 724 points, so on a board narrower than
        /// that they go under each fixture and the rest fits down to the smallest window's 664.
        public static let fixtureDate: CGFloat = 104
        public static let opponentMinimum: CGFloat = 110
        public static let importance: CGFloat = 146
        public static let tacticMinimum: CGFloat = 110
        public static let fixtureState: CGFloat = 104
        public static let fixtureActions: CGFloat = 150
        /// A fixture's suggestion reasons start under its importance note unless that leaves them less than this; then
        /// they take the row's whole width.
        public static let suggestionReasonsMinimum: CGFloat = 280
    }
}
