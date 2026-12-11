import Foundation

enum SampleBooks {
    static let republic = Book(
        title: "The Republic",
        author: "Plato",
        coverName: "cover_republic",
        content:
        """
        Plato presents a long conversation about justice, education, and the shape of a good society. The dialogue opens with challenges to common ideas of justice and whether it benefits the powerful or truly serves the soul.

        The city-in-speech emerges as a thought experiment: roles are distributed according to aptitude, and harmony is the goal. Education is careful and formative, guiding guardians toward courage and moderation.

        The tripartite soul mirrors the city—reason, spirit, and appetite—and justice is each part doing its proper work in balance. The allegory of the cave dramatizes the ascent from opinion to knowledge, showing how difficult but necessary it is to turn toward truth.

        Plato traces political decline from aristocracy to tyranny and argues that only rulers trained to love wisdom can govern well. The Republic remains a study in how personal virtue and civic order depend on one another.
        """
    )

    static let meditations = Book(
        title: "Meditations",
        author: "Marcus Aurelius",
        coverName: "cover_meditations",
        content:
        """
        The Roman emperor writes privately about discipline, humility, and the practice of philosophy amid duty. He reminds himself to accept events beyond control and to govern his responses with reason.

        The work turns toward daily exercises: examine judgments, be just to others, and avoid resentment. He seeks perspective by contemplating impermanence and the vastness of nature.

        Duty is not a burden when aligned with character. By doing the work at hand and refusing distraction, the mind remains steady. The book’s tone is calm and practical, offering a guide for living with integrity in public and in private.
        """
    )

    static let fiveRings = Book(
        title: "The Book of Five Rings",
        author: "Miyamoto Musashi",
        coverName: "cover_five_rings",
        content:
        """
        Musashi describes strategy through five elements: Earth, Water, Fire, Wind, and Void. He links technical skill with clear perception, teaching that fixation is defeat and adaptability is strength.

        The Earth book lays foundations: posture, timing, and a straightforward gaze. Water teaches flexibility; the mind must take the shape of circumstance without losing form.

        Fire treats intensity and decisive action. Wind surveys rival schools to learn without imitation. The final book, Void, directs attention beyond technique toward an empty clarity that recognizes what must be done without hesitation.
        """
    )

    static let mazeRunner = Book(
        title: "The Maze Runner",
        author: "James Dashner",
        coverName: "cover_maze_runner",
        content:
        """
        A boy awakens in a rising lift with no memory and arrives in a place called the Glade, a makeshift camp bordered by vast moving walls. Outside lies a shifting labyrinth patrolled by deadly machines.

        The Gladers map passages by day and barricade themselves at night. When the pattern changes and supplies falter, the fragile order begins to crack. A newcomer triggers events that force a push for escape.

        The story focuses on loyalty, fear, and the pressure to act when knowledge is incomplete. Choices made in urgency reveal character, and the maze becomes a test of purpose as much as survival.
        """
    )

    static let all: [Book] = [republic, meditations, fiveRings, mazeRunner]
}
