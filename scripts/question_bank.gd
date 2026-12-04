class_name QuestionBank
extends RefCounted
## Python question bank for CodeWorlds minigames (Sanai Ticket #11).
##
## Every question uses the SAME keys battle.gd already reads, so the battle
## screen can use these with no format changes:
##   "q"        : String         the question text
##   "choices"  : Array[String]  the answer buttons
##   "answer"   : int            index of the correct choice (0-based)
## Extra keys (battle.gd ignores keys it doesn't use):
##   "code"        : String  optional Python snippet, shown in a monospace box
##   "topic"       : String  e.g. "syntax", "data_types", "oop"
##   "difficulty"  : int     1 = easy, 2 = medium, 3 = hard
##   "hint"        : String  shown after a wrong try (tutorial only)
##   "explanation" : String  shown after the correct answer

## Practice questions used only by the tutorial.
const TUTORIAL: Array[Dictionary] = [
	{
		"topic": "syntax",
		"difficulty": 1,
		"q": "Which line prints Hello, World! in Python?",
		"choices": [
			'print("Hello, World!")',
			'echo "Hello, World!"',
			'console.log("Hello, World!")',
			'printf("Hello, World!");',
		],
		"answer": 0,
		"hint": "Python's output function is a plain English word.",
		"explanation": "print() is Python's built-in way to show output. The rest come from other languages like Bash, JavaScript and C.",
	},
	{
		"topic": "data_types",
		"difficulty": 1,
		"q": "What does this code print?",
		"code": "x = 3.14\nprint(type(x))",
		"choices": ["<class 'int'>", "<class 'float'>", "<class 'str'>", "<class 'decimal'>"],
		"answer": 1,
		"hint": "Look closely at the number. Does it have a decimal point?",
		"explanation": "Numbers with a decimal point are floats. 3 would be an int, and \"3.14\" in quotes would be a str.",
	},
]

## Main battle questions: the 20 questions written in minigame.gd (Minigame.QA).
const QUESTIONS: Array[Dictionary] = Minigame.QA


## Returns the question text with its code snippet (if any) appended.
static func full_text(question: Dictionary) -> String:
	var code: String = question.get("code", "")
	if code.is_empty():
		return question["q"]
	return "%s\n\n%s" % [question["q"], code]
