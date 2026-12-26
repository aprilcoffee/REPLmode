REPL Mode for Processing 4
==========================

About
-----
This mode adds in a Read-Evaluate-Print-Loop console to processing in the form of a tab at the bottom. The console enables users to type in processing code and to view the output of this code immediately. Each subsequent line of code shows the output incrementally, much like how an REPL Console for any interpretive language (like Python and the Linux bash terminal) would. The console also provides options to undo commands, to convert the valid commands entered so far into a function, and so on.  
  
The mode also brings hot swapping to the table. This enables the user to view changes made to the sketch without the need for restarting the sketch.

Quick start
-----------
1. Download the latest build: on GitHub, open **Actions**, then the latest **Build**
   run, and download the `REPLMode-processing-4.3` artifact at the bottom. Unzip it.
2. Quit Processing, then run the installer that's in the unzipped folder:
   * **Windows:** double-click `install.cmd`.
   * **macOS / Linux:** open a terminal in that folder and run `bash install.sh`.

   It finds your sketchbook, moves any older REPL Mode to a backup folder, and
   installs the new one. See [Installing](#installing) for options.
3. Start Processing and choose **REPL Mode** from the mode menu at the top right.
4. **Try the console:** open the **REPL** tab at the bottom and type
   `init 400 400`, then `ellipse(200, 200, 100, 100);`.
5. **Try hot swapping:** run a sketch, leave its window open, change something inside
   `draw()` and save (Ctrl/Cmd+S). The window updates without restarting.

If an existing sketch opens in Java mode, switch it to REPL Mode once from the mode
menu; Processing remembers the choice in `sketch.properties`.

Using the REPL Mode- a 2 minute guide
-------------------------------------

Using the additional features of the mode is simple:

*   **REPL Console**
    *   First, initialize the console with the init keyword.
    *   Next, type in absolutely anything into the console, and watch the output come alive!
    *   To split a single function call into multiple lines, press the Enter key after a comma.
    *   For more information about the init keyword, and for a list of keywords available, type help.
*   **Hot swapping**
    *   Create a new sketch, type stuff in, and save it. Alternately, open an existing sketch.
    *   Run the sketch, and leave the sketch window open.
    *   Make required changes to the sketch, and voilà! Hot swapped!


Requirements
------------
* Processing 4.3 or later.
* To build: a JDK 17 or newer and [Gradle](https://gradle.org/install/) 8.x.

Older versions of this mode (1.x) targeted Processing 3 and relied on
HotswapAgent/DCEVM; they do not work with Processing 4.

Installing
----------
The installer (`install.sh` for macOS/Linux, `install.ps1` + `install.cmd` for
Windows) comes with every build, next to `REPLMode.zip`. It:

1. reads your sketchbook location from Processing's settings
   (`sketchbook.path.four` in `preferences.txt`);
2. finds any REPL Mode already in `<sketchbook>/modes`, whatever its folder is
   called, and moves it (never deletes it) to `<sketchbook>/REPLMode-backups/`;
3. installs the new mode as `<sketchbook>/modes/REPLMode`. Processing only
   loads a mode whose folder name matches its jar, so the name must be exactly
   `REPLMode`.

It accepts `REPLMode.zip`, the zip you download from GitHub Actions (which has
`REPLMode.zip` inside), or an unzipped `REPLMode` folder. Options:

| macOS / Linux | Windows (PowerShell) | |
|---|---|---|
| `bash install.sh path/to/REPLMode.zip` | `.\install.ps1 C:\path\to\REPLMode.zip` | install from a specific file or folder |
| `--sketchbook DIR` | `-Sketchbook DIR` | use this sketchbook instead of the one in Processing's settings |
| `--yes` | `-Yes` | don't ask before moving an old REPL Mode |
| `--uninstall` | `-Uninstall` | remove REPL Mode (moved to the backup folder) |

To install by hand instead: quit Processing, remove any older REPL Mode from
`<sketchbook>/modes`, and copy the `REPLMode` folder there so that you have
`modes/REPLMode/mode/REPLMode.jar`.

On Windows, if SmartScreen warns about `install.cmd`, click **More info** and
then **Run anyway**, or right-click `install.ps1` and choose **Run with PowerShell**.

Building from Source
--------------------
1. Tell the build where Processing is installed, either in `gradle.properties`
   or on the command line. `processing.path` is the folder that contains
   `lib/`, `core/` and `modes/`:
   * Linux: wherever you extracted the download, e.g. `/opt/processing-4.3`
   * Windows: e.g. `C:/Program Files/Processing`
   * macOS: `/Applications/Processing.app/Contents/Java`
2. Build and install:
   ```bash
   gradle installMode -Pprocessing.path=/path/to/processing
   ```
   This compiles against that Processing version, assembles the mode in
   `build/mode/REPLMode` and copies it into `<sketchbook>/modes/REPLMode`.
   The sketchbook defaults to `~/Documents/Processing` (`~/sketchbook` on
   Linux); set `sketchbook.path` if yours lives elsewhere.
3. Restart Processing.

Other tasks: `gradle build` (assemble only) and `gradle distZip`
(`build/dist/REPLMode.zip`, `REPLMode.txt` and the install scripts, for a
release).

The build copies `keywords.txt` and the `theme/` icons from the Java mode of
the Processing you compile against, since Java mode loads them from the
current mode's folder.

Using the hot-swapper
---------------------

Run the sketch and leave the sketch window open. Edit the code and save
(Ctrl/Cmd+S): the new code is swapped into the running sketch without
restarting it.

Hot swapping uses the JVM's built-in class redefinition (through the debugger
connection Processing already opens to every sketch), so it can change the
*bodies* of existing functions. If you add or remove a function, a global
variable or a class, or change a function's parameters, the change can't be
swapped in and REPL Mode restarts the sketch for you instead.

The REPL Console Commands
-------------------------
* The REPL Mode Console supports pretty much anything that can be entered in the draw() method of processing- basic shapes, variable declarations, control constructs (`if-else`, `for`, `while`, etc.) and so on.
* In order to import a library, simply type `import awesome.cool.supercool.*;` in a new line in the REPL Console.
* The REPL Mode Console also has the following **`command words`**, used to issue commands to the REPL Console:
  * **`init`**: Represents the first command issued to the REPL Mode Console, to initialize the it. Also used to pass in details about width and height of the sketch the console has to display. May take the following forms:
    * `init`: The basic form, initializes the REPL Console to display a sketch of size 100x100
    * `init w h`: Initializes the console to display a sketch of width w and height h. Equivalent to calling `size(w,h);` in the `setup()` method
    * `init w h r`: Initializes the console to display a sketch of width w and height h, and to use a renderer of type r, where r is a string that may take values `P2D` or `P3D`. Equivalent to calling `size(w,h,"P2D");` or `size(w,h,"P3D");` in the `setup()` method
  * **`resize`**: Allows the user to resize sketch that the REPL console displays without losing the contents of the sketch. Can be run in one of the following 3 ways, each similiar to their `init` counterparts:
    * `resize`
    * `resize w h`
    * `resize w h r`
  * **`clear`**: Used to clear the REPL Console without affecting anything else.
  * **`undo`**: Used to undo a (set of) statement(s). Note that command statements cannot be undone. Can be called in one of 2 ways:
    * `undo`: Undoes the last valid statment.
    * `undo x`: Undoes the last x statements.
  * **`redo`**: Used to redo a (set of) statement(s). Note that a redo can only be performed immendiately after an undo. Can be called in one of 2 ways:
    * `redo`: "Redoes" the last undo
    * `redo x`: "Redoes" the last x statements undone by an undo
  * **`codify`**: Used to get a method that, if called, displays everything currently visible in the sketch window. More precisely, it adds a method of the void return type to the current tab, the method body consisting of all statements used to display the output visible at present (i.e., all statements from the last init, excluding those undone). Takes the format `codify x`, where x is a string representing the method name.

Navigating in the REPL Console
------------------------------
* A single statement may be entered in a new line, for example,
  ```
  >> rect(20,20,40,40);
  ```
* A statement block may take 2 forms:
  * A single function call spilt over multiple lines (ending with a comma on the first line, and a semi-colon on the last), for example:
    ```
    >> rect(20, 20, 
    ...    40, 40);
    ```
  * A statement block split over multiple lines (ending with an opening curly brace on the first line, and a closing curly brace on the last), for example:
    ```
    >> if (true) {
    ...    if (true) {
    ...    print("I love processing");
    ...    }
    ...    }
    ```
* Command history may be easily navigated with the up and down arrow keys, much like a typical console
* To copy text, right click in the console, select `Mark`, mark the required text, right-click again, and select `Copy`. To copy everything, simply right-click and select `Copy All`

Use case
---------
The REPL Mode is very similar to the Java Mode, and supports everything that the Java Mode does.  
However, it aims to bring 2 new features to the table:

*   **REPL Console**: The REPL mode contains an REPL Console for easy, quick, handy, convenient prototyping
*   **Hot swapping**: The REPL mode permits restartless hot-swapping of a sketch, saving developer time

A typical "interaction" with the REPL Console may look like the following:

![image](https://joelmoniz.files.wordpress.com/2015/06/repl_output_usecase.png?w=716)

Bugs and Feature requests
-------------------------
Please file bugs and feature requests [here](https://github.com/aprilcoffee/REPLmode/issues).

Acknowledgements
----------------
A huge thank you to [Manindra Moharana](http://www.mkmoharana.com/) for helping me out every step of the way- in figuring out how to implement the UI, how to get the REPL part up and running, suggesting using the hot swapper, reviewing and testing everything extremely thoroughly, and so much more.  
Special thanks to [Florian Jenett](http://www.florianjenett.de/) for first conceiving the idea of an REPL Mode, for helping me out with the UI, and for suggesting a bunch of new handy features.

Processing 4 port
-----------------
The original mode was written by Joel Moniz for Processing 3 during Google
Summer of Code 2015 ([joelmoniz/REPLmode](https://github.com/joelmoniz/REPLmode)).
Version 2.0 ports it to Processing 4: it builds with Gradle against an
installed Processing, targets Java 17, and replaces the bundled
HotswapAgent with hot swapping over the sketch's existing JDI connection.
