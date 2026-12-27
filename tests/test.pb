EnableExplicit

Global.s tempDirectory = GetTemporaryDirectory()
Global.s workingDirectory
Global.s SEPARATOR = "/"
Global.s NATIVES_CLASSIFIER = "natives-linux"

Global.i downloadOkButton
Global.i downloadThread
Global.i downloadThreadsAmount
Global.i asyncDownload
Global.i downloadState, downloadProgress, downloadLinesTotal, downloadLinesLeft, downloadFailed
Global.i versionsGadget, playButton, javaListGadget
Global.i progressBar, filesLeft, progressWindow, downloadingClientTextGadget
Global.i versionsDownloadGadget, downloadVersionButton
Global.i forceDownloadMissingLibraries
Global.s versionsManifestString
Global.i useCustomJavaDefault = 0

Declare generateProfileJson()
Declare CreateDirectoryRecursive(path.s)
Declare.s fileRead(pathToFile.s)

IncludeFile "../src/core.pb"

Global.i testsPassed, testsFailed

Procedure Check(condition.i, testName.s)
  If condition
    testsPassed + 1
  Else
    testsFailed + 1
    PrintN("FAIL: " + testName)
  EndIf
EndProcedure

Define.i file, pos
Define.s line1, line2, line3

workingDirectory = RTrim(GetTemporaryDirectory(), "/") + "/vortex_launcher_tests"
tempDirectory = workingDirectory + "/"
CreateDirectory(tempDirectory)

; PathIsSafe
Check(Bool(PathIsSafe("..") = 0), "PathIsSafe rejects ..")
Check(Bool(PathIsSafe("/abs") = 0), "PathIsSafe rejects absolute paths")
Check(Bool(PathIsSafe("a/../b") = 0), "PathIsSafe rejects traversal")
Check(Bool(PathIsSafe("a/b.txt") = 1), "PathIsSafe allows normal relative path")
Check(Bool(PathIsSafe("a\..\b") = 0), "PathIsSafe rejects backslash traversal")

; Library rules
Check(Bool(RuleAllows("allow", "linux") = 1), "RuleAllows allows linux")
Check(Bool(RuleAllows("allow", "empty") = 1), "RuleAllows allows empty")
Check(Bool(RuleAllows("allow", "osx") = 0), "RuleAllows rejects osx allow rule")
Check(Bool(RuleAllows("allow", "windows") = 0), "RuleAllows rejects windows allow rule")
Check(Bool(RuleAllows("disallow", "linux") = 0), "RuleAllows rejects linux disallow rule")
Check(Bool(RuleAllows("disallow", "empty") = 0), "RuleAllows rejects empty disallow rule")
Check(Bool(RuleAllows("disallow", "osx") = 1), "RuleAllows ignores osx disallow rule")
Check(Bool(RuleAllows("disallow", "windows") = 1), "RuleAllows ignores windows disallow rule")

; Synchronous retry line positioning
DeleteFile(tempDirectory + "retry_lines.txt")
If CreateFile(0, tempDirectory + "retry_lines.txt")
  WriteStringN(0, "first::dest1::1")
  WriteStringN(0, "second::dest2::2")
  CloseFile(0)
EndIf

file = ReadFile(#PB_Any, tempDirectory + "retry_lines.txt")
If file
  line1 = ReadDownloadLine(file, @pos)
  line2 = ReadDownloadLine(file, @pos)
  Check(Bool(line1 = "first::dest1::1"), "ReadDownloadLine reads first line")
  Check(Bool(line2 = "second::dest2::2"), "ReadDownloadLine reads second line")
  FileSeek(file, pos, #PB_Absolute)
  line3 = ReadDownloadLine(file, @pos)
  Check(Bool(line3 = "second::dest2::2"), "retry seeks back to same line")
  CloseFile(file)
Else
  Check(0, "retry temp file opens")
EndIf

; DownloadLog append
DeleteFile(workingDirectory + SEPARATOR + "vlauncher_download.log")
DownloadLog("first log message")
DownloadLog("second log message")

file = ReadFile(#PB_Any, workingDirectory + SEPARATOR + "vlauncher_download.log")
If file
  line1 = ReadString(file)
  line2 = ReadString(file)
  CloseFile(file)
  Check(Bool(FindString(line1, "first log message") > 0), "DownloadLog keeps first line")
  Check(Bool(FindString(line2, "second log message") > 0), "DownloadLog appends second line")
Else
  Check(0, "DownloadLog creates log file")
EndIf

DeleteFile(workingDirectory + SEPARATOR + "vlauncher_download.log")
DeleteFile(tempDirectory + "retry_lines.txt")

If testsFailed = 0
  PrintN("All " + Str(testsPassed) + " tests passed.")
  End 0
Else
  PrintN(Str(testsFailed) + " test(s) failed, " + Str(testsPassed) + " passed.")
  End 1
EndIf
