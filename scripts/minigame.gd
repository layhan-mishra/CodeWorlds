class_name Minigame

## The Python minigame questions: 15-20 total, starting easy and getting
## harder as the player progresses. Same keys as the tutorial questions.
## The actual minigame Q&A will mimic/be similar to the tutorial first shown.
## If the person gets the question correct, they should proceed with the game
## and be allowed to collect a "codemal" (handled in battle.gd).
##
## Rules for writing questions:
##   - Code snippets go in "code" (use \n for new lines), never inside "q".
##   - A string can't contain its own kind of quote: use \" or wrap it in '...'.
##   - Keep "code" to 4 lines or fewer so it fits on the 360 px screen.
##   - Run scenes/question_tester.tscn (F6) after every change.

const QA : Array[Dictionary] = [
	{
		"topic": "syntax",
		"difficulty": 1,
		"q": "How does Python know which lines belong inside an 'if' block?",
		"choices": [
			"the keyword end",
			"Curly Brackets {}",
			"Indentation",
			"Semicolons ;",
		],
		"answer": 2,
		"hint": "Be mindful of how the lines line up.",
		"explanation": "Python uses indentation (usually 4 spaces) to group lines into a block. Other languages use {} (C++, Java, Go) or end (e.g. Ruby, Lua, Pascal).",
	},
	{
		"topic": "syntax",
		"difficulty": 1,
		"q": "Which of these is a valid variable name?",
		"choices": [
			"my_score",
			"2nd_score",
			"my-score",
			"class",
		],
		"answer": 0,
		"hint": "Names can't start with a number, can't use -, and can't be Python keywords.",
		"explanation": "my_score uses only letters & underscores. 2nd_score starts with a number, my-score has a minus sign, and class is a reserved keyword.",
	},
	{
		"topic": "data_types",
		"difficulty": 1,
		"q": "What does this print?",
		"code": 'x = "5" + "5"\nprint(x)',
		"choices": [
			"10",
			"55",
			"1001",
			"25",
		],
		"answer": 1,
		"hint": "The quotes make these strings; no actual arithmetic happens here.",
		"explanation": "These are strings, and + joins (concatenates) strings together, so the result is the string \"55\".",
	},
	{
		"topic": "data_types",
		"difficulty": 1,
		"q": "Which of these is a boolean (bool) value?",
		"choices": [
			"1",
			"NULL",
			'"True"',
			"True",
		],
		"answer": 3,
		"hint": "Booleans are capitalized with no quotes.",
		"explanation": "Booleans have two values: True or False. They're used for comparisons, if statements, loops & logic.",
	},
	{
		"topic": "strings",
		"difficulty": 1,
		"q": "What does this print?",
		"code": 'word = "Python"\nprint(word[0])',
		"choices": [
			"P",
			"n",
			"y",
			"Python",
		],
		"answer": 0,
		"hint": "Python starts counting from 0.",
		"explanation": "Python counts positions from 0, not 1: word[0] = P, word[1] = y, word[2] = t, and so on.",
	},
	{
		"topic": "booleans",
		"difficulty": 1,
		"q": "What does this print?",
		"code": "print(5 > 3 and 2 > 4)",
		"choices": [
			"True",
			"False",
			"Error",
			"None",
		],
		"answer": 1,
		"hint": "and needs BOTH sides to be True.",
		"explanation": "5 is greater than 3, BUT 2 is not greater than 4. and is only True when BOTH sides are True, not just one.",
	},
	{
		"topic": "control_flow",
		"difficulty": 2,
		"q": "What does this print?",
		"code": 'if 15 > 10:\n    print("big")\nelse:\n    print("small")',
		"choices": [
			"big",
			"small",
			"Error",
			"big small",
		],
		"answer": 0,
		"hint": "Only one branch of an if/else runs.",
		"explanation": "15 > 10 is True, so only the if branch runs.",
	},
	{
		"topic": "loops",
		"difficulty": 2,
		"q": "Which numbers does this print?",
		"code": "for i in range(3):\n    print(i)",
		"choices": [
			"0 1 2",
			"1 2 3",
			"0 1 2 3",
			"3",
		],
		"answer": 0,
		"hint": "range(3) starts at 0 and stops BEFORE 3.",
		"explanation": "range(3) gives 0, 1, 2: it starts at 0 and stops before 3.",
	},
]
