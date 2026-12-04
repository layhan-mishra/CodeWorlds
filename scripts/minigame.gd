class_name Minigame

## The Python minigame questions: 15-20 total, starting easy and getting
## harder as the player progresses. Same keys as the tutorial questions.
## The actual minigame Q&A will mimic/be similar to the tutorial first shown.
## If the person gets the question correct, they should proceed with the game
## and be allowed to collect a "codemal" (handled in battle.gd).
##
## Rules for writing questions:
##   -Code snippets go in "code" (use \n for new lines), never inside "q".
##   -A string can't contain its own kind of quote: use \" or wrap it in '...'.
##   -Keep "code" to 4 lines or fewer so it fits on the 360 px screen.
##   -Run scenes/question_tester.tscn (F6) after every change.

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
		"topic": "data types",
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
		"topic": "data types",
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
		"topic": "control flow",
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


	{
		"topic": "classes objects",
		"difficulty": 2,
		"q": "What is an object?",
		"choices": [
			"An instance of a class",
			"A pattern of characters",
			"A list that stores many items",
			"A type of loop",
		],
		"answer": 0,
		"hint": "It's a reusable creation based on a class.",
		"explanation": "Objects represent a specific implementation of the class & hold data.",
	},
	{
		"topic": "classes & objects",
		"difficulty": 2,
		"q": "What is a class?",
		"choices": [
			"Inheriting from another class",
			"A blueprint for creating objects",
			"An ordered, changeable list",
			"A single value, e.g. 5",
		],
		"answer": 1,
		"hint": "Individual cars represent objects, yet the guidelines on how to build those cars are based on a blueprint.",
		"explanation": "A class is a blueprint that defines the attributes & methods its objects will have.",
	},
	{
		"topic": "OOP",
		"difficulty": 2,
		"q": "What are the two building blocks of OOP (Object Oriented Programming)?",
		"choices": [
			"getters & setters",
			"int & double",
			"classes & objects",
			"loops & if statements",
		],
		"answer": 2,
		"hint": "An object is created based on a template/blueprint.",
		"explanation": "Objects are instances of a class filled with actual values. Classes are the blueprint for those objects.",
	},
	{
		"topic": "dictionaries",
		"difficulty": 3,
		"q": "What are dictionaries?",
		"choices": [
			"A method that sets up new objects",
			"An ordered, unchangeable list",
			"Changeable key:value pairs",
			"Nodes connected by edges",
		],
		"answer": 2,
		"hint": "Think of a real dictionary: you look up a word to find its definition.",
		"explanation": "A dictionary stores data in key:value pairs, like a word (key) and its definition (value).",
	},


	{
		"topic": "classes & objects",
		"difficulty": 2,
		"q": "What does this print?",
		"code": 'class Dog:\n    sound = "woof"\nd = Dog()\nprint(d.sound)',
		"choices": [
			"Dog",
			"sound",
			"woof",
			"Error",
		],
		"answer": 2,
		"hint": "d is an object made from the Dog class.",
		"explanation": "d is a Dog object, so d.sound reads the class's sound value: woof.",
	},


		{
		"topic": "init",
		"difficulty": 2,
		"q": "__init__() is a special method that runs when an object is created. Why do we use it?",
		"choices": [
			"To set up each new object's values",
			"To make a class run faster",
			"To delete objects when done",
			"To print an object's details",
		],
		"answer": 0,
		"hint": "It runs automatically, right when an object is made.",
		"explanation": "Without __init__(), you'd set each property by hand for every object. It saves repeating code and avoids mistakes.",
	},

	{
		"topic": "init",
		"difficulty": 3,
		"q": "What does this print?",
		"code": 'class Hero:\n    def __init__(self, name):\n        self.name = name\nprint(Hero("Ana").name)',
		"choices": [
			"name",
			"Ana",
			"self",
			"Hero",
		],
		"answer": 1,
		"hint": "__init__ runs when the object is created.",
		"explanation": "__init__ saves \"Ana\" into self.name, so .name gives back Ana.",
	},


	{
		"topic": "dictionaries",
		"difficulty": 3,
		"q": "What does this print?",
		"code": 'ages = {"Sam": 12, "Mia": 15}\nprint(ages["Mia"])',
		"choices": [
			"12",
			"Mia",
			"Error",
			"15",
		],
		"answer": 3,
		"hint": "The key goes inside the [ ]. What value is paired with it?",
		"explanation": "ages[\"Mia\"] looks up the key \"Mia\" and returns its paired value, 15.",
	},




	{
		"topic": "tuples",
		"difficulty": 3,
		"q": "What happens when this code runs?",
		"code": "point = (3, 4)\npoint[0] = 10",
		"choices": [
			"point becomes (10, 4)",
			"point becomes (10,)",
			"Nothing happens",
			"Error: tuples can't be changed",
		],
		"answer": 3,
		"hint": "Can a tuple be changed after it's made?",
		"explanation": "Tuples are immutable: they can't be changed after they're created, so Python raises a TypeError.",
	},



	{
		"topic": "sets",
		"difficulty": 3,
		"q": "What does this print?",
		"code": "nums = {1, 2, 2, 3, 3, 3}\nprint(len(nums))",
		"choices": [
			"3",
			"6",
			"1",
			"Error",
		],
		"answer": 0,
		"hint": "What does a set do with duplicate values?",
		"explanation": "Sets only keep unique values, so nums is {1, 2, 3} and its length is 3.",
	},

	{
		"topic": "stacks & queues",
		"difficulty": 3,
		"q": "Which data structure works like a line at a store: first in, first out (FIFO)?",
		"choices": [
			"Stack",
			"Queue",
			"Set",
			"Tuple",
		],
		"answer": 1,
		"hint": "Who gets served first in a line?",
		"explanation": "A queue is FIFO: the first item added is the first removed. A stack is LIFO, like a pile of plates.",
	},

	{
		"topic": "inheritance",
		"difficulty": 3,
		"q": "Fill in the blank so Animal's __init__() runs too:",
		"code": 'class Dog(Animal):\n    def __init__(self, name):\n        ____\n        self.sound = "woof"',
		"choices": [
			"Animal = name",
			"self.Animal(name)",
			"super().__init__(name)",
			"import Animal",
		],
		"answer": 2,
		"hint": "Which choice calls the parent class?",
		"explanation": "super() is the parent class, so this runs Animal's __init__().",
	},


]

