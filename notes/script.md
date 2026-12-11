# Script v7 — How we ran Qwen 4 35B on one 16 GB gaming card, then three scenes it built
# Opens with the user's raw phone clip (own voice, not TTS): snake game written live in pi, fumble pauses cut.
# HOOK, THE MACHINE and STEPS ONE to THREE are the user's own wording (2026-12-11), fixed only for TTS.

## HOOK
In the last few videos I got comments from people telling me that if I run Qwen four on a rented GPU, that is not really running it locally.
Fair enough!
So, we ran Qwen four, thirty five B, with a speed of two hundred tokens per second on an RTX forty seventy T I Super card.
And five thousand tokens per second for reading.
This valley, with its train, its town and its waterfall, were all written by Qwen four on one sixteen gig gaming card.
And this time I didn't rent the GPU, it's my own gaming PC.
Qwen writes on it at about two hundred tokens a second, which is far faster than you can read.
But it didn't start there.
On day one the same card gave us a hundred and twenty one, a small window and an agent that couldn't even send its first message.
So in this video I'll show you every step we took to run it, with the speed at each stage, and at the end you'll see three scenes it built.

## THE MACHINE
So as you already know now, the machine that we're running is an RTX forty seventy T I Super with sixteen gigs of memory, and it sits in a normal Windows desktop with thirty two gigs of RAM.
Our model is the three bit file of Qwen four, thirty five B.
The server reported that file at almost twenty nine gigs, and that's nearly twice what the card holds.
You might think that kills it.
Well, the model card says only about three billion of its thirty five billion weights work on each token.
And the card plus the RAM add up to forty eight gigs, so the whole file can sit in memory at once, with room to spare.

## STEP ONE, PLAIN LLAMA
Step one was plain llama dot C P P.
The server came up with a window of sixty five thousand tokens, one slot and no picture input.
Our first test was short.
It wrote three hundred and twenty seven tokens in two point seven seconds, which is a hundred and twenty one tokens a second.
Guess ahead was already on, and it's pulling its weight, because the log says a hundred and fifty two of a hundred and seventy four guessed tokens were kept.

## STEP TWO, AN AGENT
Step two was an agent, and the first one failed.
We opened OpenCode with our usual setup, and its first request was a hundred and five thousand tokens long before we'd typed a single word.
The window was sixty five thousand.
So the server refused it.
And that wasn't Qwen's fault, it was ours, because a plugin and a tool server load on every start.
Then we tried pi, a smaller coding agent.
We gave pi four values, the address, the model name, the window and the longest answer.
That's it, and with those it wrote a file and ran it on the first go.

## STEP THREE, THE FULL WINDOW
Step three was the window.
The server was restarted with the model's full two hundred and sixty two thousand tokens.
But pi didn't notice, and kept showing sixty six thousand.
It doesn't ask the server, it reads its own settings file, so you have to change that number by hand.
Later it also told us the model can't see pictures, and that's the same file again.

## STEP FOUR, STRATA
Step four changed the engine.
The next day the same card was serving the same three bit model through Strata, with pictures switched on.
But one test isn't much, so we measured the speed at five sizes.
On an empty context, which is what you'd see in a fresh chat, our test reported between a hundred and ninety six and two hundred and nineteen tokens a second.
That's sixty to eighty percent faster than day one.
To be fair, the engine and its settings changed together, so we can't tell you which part did it.
With twelve thousand tokens inside, it wrote at a hundred and seventy two to a hundred and eighty six.
At fifty nine thousand it was back near two hundred, and at a hundred and forty seven thousand it was a hundred and seventy two.
Then we filled it.
With two hundred and thirty five thousand tokens already inside, Qwen still wrote at a hundred and sixty five.
So a very long session only costs you about a fifth of the speed.
Reading is the other number.
It reads at around five thousand tokens a second, so you'll wait longer for the first word as the prompt grows, from under three seconds at twelve thousand tokens to forty eight seconds at two hundred and thirty five thousand.
And a test photo came back described in under seven seconds.
That's one run per size, so don't treat it as a benchmark.

## OUR MACS
You might think a good laptop gets close.
Well, ours didn't.
We ran the same model on two of them that week.
An M one Pro with sixteen gigs wrote at twenty eight tokens a second on the smaller two bit file.
But with the three bit file in Strata it wrote at five, because that file doesn't fit in sixteen gigs and the Mac kept reading it from the disk.
Our M four Pro, also on a two bit file, started at forty seven.
Thirty settings later it wrote prose at fifty two and code at sixty two, and one wrong switch, flash attention off, dropped it to nine.
So the gaming card is more than three times our best Mac.

## STEP FIVE, CLAUDE CODE
Step five, Claude Code.
Strata also speaks Claude's format, so we pointed Claude Code at the PC with a few lines, the address, the model name for every tier, a long timeout and a cap of two hundred thousand tokens.
And we didn't load a single tool server this time, so the prompt stays small.

## WHAT LONG RUNS DID
Then we ran it for hours, and here's what we learned.
First, the speed doesn't fade in real work.
Whole file rewrites ran at two hundred and thirty to two hundred and forty five tokens a second with up to a hundred and forty thousand tokens of context behind them.
And over full rounds of thirty minutes or more, with all the thinking and the waiting counted, it averaged between a hundred and sixty two and a hundred and eighty three.
Second, most of what it writes isn't code.
In one round Qwen put out three hundred and seventy nine thousand tokens, and about four fifths of the text was thinking.
Third, pictures fill your window.
When Qwen took its own screenshots, the context reached two hundred and fifty thousand tokens three hours in, and pi had to squeeze it down.
With thirty pictures a round, it was at two hundred and twenty four thousand in forty eight minutes.
So now every job starts in a fresh session, and it only costs you about four seconds to read a twenty thousand token brief.
And fourth, our PC dropped off the network eighteen times in four hours.
So the script that runs each job now waits for the PC to answer again and then carries on in the same session.

## EXAMPLES
So here's what you get.
Here are three scenes, and Qwen wrote every line of them.
First, a lighthouse island.
One long prompt, and the first complete file came back in thirty four seconds and ran on the first try.
Then we sent three lists of changes, and forty minutes after the first prompt we had this.
The second is a windmill farm in the sky.
We sent one prompt and told Qwen to take screenshots after every round, fix what's bad and never stop.
Four hours and nine minutes later it had counted a hundred and five rounds, saved nine hundred and sixteen pictures and edited the file eighty seven times.
You might think nine hundred pictures means it sees everything.
But the blades of the windmill were floating beside the mill, and it didn't say a word until we pointed.
And third, the valley.
Here Claude reviews each round in plain words and Qwen writes all the code, and you can see every round side by side here.
When a broken shape had a name, like a house or the church, Qwen fixed it in one round.
But looks, like the snow and the reflections on the lake, took three or four rounds and kept coming back, because it reported them fixed without opening a picture.
And round four broke the page, with three hundred and forty three errors in the console after a clean syntax check.
So we gave it a tool that takes twelve fixed views, and a rule to look before a change and after it.
Round five turned it.
Qwen ran that tool a hundred and four times and opened ninety five pictures, and twenty five of those were the same low view of the lake.
We stopped it after sixty eight minutes.
Zero errors.
Now the lake mirrors the rock and the waterfall, and the snow comes a third of the way down.
The trees have real branches and loose leaves.
They don't look like folded paper anymore.

## END
So that's one sixteen gig card, five steps and three scenes.
In the four rounds that finished, Claude's prompts added up to about thirty five thousand characters, and Qwen answered with more than a million tokens for the price of electricity.
It's fast, but it only catches what looks wrong when it can look.
If you want the settings, the scripts and all three scenes online, tell me in the comments and I'll put them up.
