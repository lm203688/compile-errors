import Foundation

// MARK: - Narrative
//
// All of the English text in the game, in one file, so the writing can be
// reviewed without reading SwiftUI. Volume I only. Persona: the instrument
// writes in the second person, past tense, and never explains the mechanism.

enum Narrative {

    static let prologue: [String] = [
        "This room is 4.1 metres by 2.7. The ceiling is 2.6. I measured it at 02:40 with the phone in your hand, because the building had started to sound wrong and I wanted a number for it.",
        "You will want one too. Not because I am asking. Because a number does not go away.",
        "They say history turns on kings. It does not. It turns on a grain of sand that fell one second early. A stylus pressed three millimetres too far. A coin struck twice. A door left on the latch.",
        "Each one small enough to close a fist around. Each one measured by somebody, written into a record, and then the record was closed.",
        "This instrument is the same one they used. A speaker. A microphone. A clock that counts in forty-eight-thousandths of a second.",
        "Point it at a wall. Press. Listen for the part that comes back.",
        "Whatever number you get, write it in the margin. Do not round it. The margin is the only place the error is still visible."
    ]

    static let epigraph: [Int: String] = [
        1: "Everything that happened left a sound. Most of it came back.",
        2: "One metre is not a distance. It is an agreement.",
        3: "The room was too short. So he went out into the corridor.",
        4: "Two walls, one difference. He wrote the difference down, not the walls.",
        5: "A bottle is a clock that counts in pitch.",
        6: "Fill it and the note climbs. Empty it and the note falls. Nothing else changed.",
        7: "It was moving. That is all a shift means.",
        8: "By the time he looked, it had passed. So he measured the sound of it passing.",
        9: "The quietest place in a room is never where you are standing.",
        10: "Clap once. The room answers with its own size.",
        11: "Some objects answer at one number only. Find the number, find the object.",
        12: "Three numbers, one room. Now the room is a record."
    ]

    static let dossier: [Int: String] = [
        1: """
        A scribe's apprentice lost a grain of sand from the water clock. His hand moved. The stylus went three millimetres past the end of the line, and the extra stroke made one sign read as another: doubtful.

        The judge read it that way. The next judge read it that way too. Within a generation the reading was a rule, and the rule was a column on a stone.

        Nobody punished the sand.
        """,

        2: """
        A girl who could not speak carried a wax tablet to the portico. At the door the tablet struck the frame and cracked along a stroke she had already written twice.

        The reader took the mark for a scratch and put the tablet in the discard basket. The warning never reached the floor of the house.

        He went in anyway.
        """,

        3: """
        The great gun fired for fifty days and the wall held. On the fifty-first a dog jumped up onto the parapet, and the watchman who should have been below the small gate was watching the dog.

        Nobody closed the gate. It was not a gate anyone had ever closed.

        Four men came through it before the alarm bell rang.
        """,

        4: """
        A mint apprentice struck a coin with the die set a hair off centre. The rim came out with a double line, two thirds of the way round.

        That line was the same line the conspirators had agreed to look for. The man who received the coin saw it, did not spend it, and told someone.

        The rising never rose.
        """,

        5: """
        A café owner in Stockholm took three pages out of a machine's manual and put them in a drawer, because the man who left them had not paid for the coffee.

        The pages sat in the drawer for eleven weeks. Then a courier carried them west in a sugar tin.

        Nobody was punished for the coffee.
        """,

        6: """
        The baker banked the oven at ten and went up to bed. The oven door did not sit flush; it had not sat flush since spring.

        By morning one loaf was still inside, and the loaf had been baking for nine hours.

        The fire took four days and thirteen thousand houses.
        """,

        7: """
        The driver turned into a street that had been dug up and not resurfaced. The car stalled at the corner, beside a shop that sold sandwiches.

        The man who had given up an hour earlier was standing there, because he had gone to buy one.

        Nobody in the car had chosen the street.
        """,

        8: """
        The boat was on the bottom with a depth charge on its back and a torpedo in the tube. Two of the three officers in the compartment wanted to fire it.

        The third said no. He said it twice, and then he sat down, and the boat came up.

        The fisherman who saw the lights go by never knew what he had seen.
        """,

        9: """
        The satellite reported five missiles. The duty officer had thirty seconds and a screen with five dots on it, and he had been told that a real launch would come with more than five.

        He also knew that sunlight on high cloud could look like a launch, if the angle was right, in September, near dawn.

        He wrote the reason in the log and waited to be told he was wrong.
        """,

        10: """
        The ship came in with the plague aboard and a certificate that said otherwise. The certificate had been issued after one day of the required forty.

        The ship was let into the harbour. The clerk wrote the date down correctly. That was the problem — the date was correct and the count was wrong.

        Nobody had counted the days but the clerk.
        """,

        11: """
        Two men spent a year trying to get rid of a hiss in a horn antenna. They cleaned the joints. They taped over the seams. They trapped pigeons, and scrubbed out what the pigeons had left, and the hiss stayed.

        It was three degrees above absolute zero, arriving from every direction at once, all the time.

        They had been trying to remove the beginning of the universe.
        """,

        12: """
        A page was cut out of a file with a razor, along the binding, so cleanly that the next page did not show a shadow.

        The page had a number on it. The file still had its index, and the index still listed the number, and the number did not have a page.

        Thirty years later somebody counted the pages.
        """
    ]

    /// The mark the instrument leaves at the bottom of every file. It is never
    /// explained and never tappable.
    static let mark = "——0—"
}
