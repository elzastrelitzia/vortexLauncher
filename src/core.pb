; src/core.pb - shared procedures for Vortex Launcher (Linux only)
; Concatenated after src/launcher.pb by build.sh; not standalone.
Declare.i PathIsSafe(relativePath.s)

Procedure findInstalledVersions()
  Protected.s dirName, chosenVer = ReadPreferenceString("ChosenVer", "")
  Protected.i directory, chosenFound

  directory = ExamineDirectory(#PB_Any, "versions", "*")

  DisableGadget(playButton, 0)
  DisableGadget(versionsGadget, 0)

  If directory
    While NextDirectoryEntry(directory)
      If DirectoryEntryType(directory) = #PB_DirectoryEntry_Directory
        dirName = DirectoryEntryName(directory)

        If dirName <> ".." And dirName <> "."
          If FileSize("versions" + SEPARATOR + dirName + SEPARATOR + dirName + ".json") > -1
            If Not chosenFound And dirName = chosenVer
              chosenFound = 1
            EndIf

            AddGadgetItem(versionsGadget, -1, dirName)
          EndIf
        EndIf
      EndIf
    Wend

    FinishDirectory(directory)

    If chosenFound
      SetGadgetText(versionsGadget, chosenVer)
    Else
      SetGadgetState(versionsGadget, 0)
    EndIf
  EndIf

  If Not CountGadgetItems(versionsGadget)
    DisableGadget(playButton, 1)
    DisableGadget(versionsGadget, 1) : AddGadgetItem(versionsGadget, 0, "Versions not found") : SetGadgetState(versionsGadget, 0)
  Else
    generateProfileJson()
  EndIf
EndProcedure

Procedure.s parseVersionsManifest(versionType.i = 0, getClientJarUrl.i = 0, clientVersion.s = "")
  Protected.i jsonFile, jsonObject, jsonVersionsArray, jsonArrayElement, i
  Protected.s url

  jsonFile = ParseJSON(#PB_Any, versionsManifestString)

  If jsonFile
    jsonObject = JSONValue(jsonFile)

    jsonVersionsArray = GetJSONMember(jsonObject, "versions")

    For i = 0 To JSONArraySize(jsonVersionsArray) - 1
      jsonArrayElement = GetJSONElement(jsonVersionsArray, i)

      If getClientJarUrl = 0 And versionType = 0 And GetJSONString(GetJSONMember(jsonArrayElement, "type")) <> "release"
        Continue
      EndIf

      If getClientJarUrl = 0
        AddGadgetItem(versionsDownloadGadget, -1, GetJSONString(GetJSONMember(jsonArrayElement, "id")))
      Else
        If GetJSONString(GetJSONMember(jsonArrayElement, "id")) = clientVersion
          url = GetJSONString(GetJSONMember(jsonArrayElement, "url"))
          FreeJSON(jsonFile)

          ProcedureReturn url
        EndIf
       EndIf
    Next

    FreeJSON(jsonFile)
  Else
    AddGadgetItem(versionsDownloadGadget, -1, "Error")
    DisableGadget(downloadVersionButton, 1)
  EndIf

  SetGadgetState(versionsDownloadGadget, 0)
EndProcedure

Procedure.i RuleAllows(action.s, osName.s)
  If action = "allow"
    ProcedureReturn Bool(osName = "empty" Or osName = "linux")
  EndIf

  ProcedureReturn Bool(osName <> "empty" And osName <> "linux")
EndProcedure

Procedure.s parseLibraries(clientVersion.s, prepareForDownload.i = 0, librariesString.s = "")
  Protected.i jsonLibrariesArray, jsonArrayElement, jsonFile, fileSize, downloadListFile, zipFile
  Protected.i jsonArtifactsMember, jsonDownloadsMember, jsonUrlMember, jsonClassifiersMember, jsonNativesMember
  Protected.i jsonRulesMember, jsonRulesOsMember
  Protected.i i, k
  Protected.i allowLib, skipLib

  Protected.s libName, libNameBase, libsString, packFileName, url
  Protected.s jsonRulesOsName
  Protected Dim libSplit.s(4)

  If prepareForDownload = 1
    downloadListFile = OpenFile(#PB_Any, tempDirectory + "vlauncher_download_list.txt")
    FileSeek(downloadListFile, Lof(downloadListFile), #PB_Relative)
  EndIf

  UseZipPacker()

  jsonFile = ParseJSON(#PB_Any, fileRead("versions" + SEPARATOR + clientVersion + SEPARATOR + clientVersion + ".json"))

  If jsonFile
    jsonLibrariesArray = GetJSONMember(JSONValue(jsonFile), "libraries")

    For i = 0 To JSONArraySize(jsonLibrariesArray) - 1
      jsonArrayElement = GetJSONElement(jsonLibrariesArray, i)
      allowLib = 1
      skipLib = 0
      url = ""
      fileSize = 0

      jsonRulesMember = GetJSONMember(jsonArrayElement, "rules")

      If jsonRulesMember
        For k = 0 To JSONArraySize(jsonRulesMember) - 1
          jsonRulesOsName = "empty"
          jsonRulesOsMember = GetJSONMember(GetJSONElement(jsonRulesMember, k), "os")

          If jsonRulesOsMember
            jsonRulesOsName = GetJSONString(GetJSONMember(jsonRulesOsMember, "name"))
          EndIf

          If Not RuleAllows(GetJSONString(GetJSONMember(GetJSONElement(jsonRulesMember, k), "action")), jsonRulesOsName)
            allowLib = 0
          EndIf
        Next
      EndIf

      If allowLib
        libName = GetJSONString(GetJSONMember(jsonArrayElement, "name"))

        libSplit(4) = ""
        For k = 1 To 4
          libSplit(k) = StringField(libName, k, ":")
        Next

        libNameBase = ReplaceString(libSplit(1), ".", "/") + "/" + libSplit(2)
        libName = libNameBase + "/" + libSplit(3) + "/" + libSplit(2) + "-" + libSplit(3)

        If librariesString <> ""
          If FindString(librariesString, libNameBase + "/")
            skipLib = 1
          EndIf
        EndIf

        If libSplit(4)
          libName + "-" + libSplit(4)
        EndIf

        ; Skip libraries whose metadata-derived path escapes the libraries directory
        If Not PathIsSafe(libName)
          Continue
        EndIf

        If prepareForDownload = 1
          jsonDownloadsMember = GetJSONMember(jsonArrayElement, "downloads")

          If jsonDownloadsMember
            jsonArtifactsMember = GetJSONMember(jsonDownloadsMember, "artifact")
            jsonClassifiersMember = GetJSONMember(jsonDownloadsMember, "classifiers")

            If jsonClassifiersMember
              jsonNativesMember = GetJSONMember(jsonClassifiersMember, NATIVES_CLASSIFIER)

              If jsonNativesMember
                url = GetJSONString(GetJSONMember(jsonNativesMember, "url"))

                If url <> ""
                  fileSize = GetJSONInteger(GetJSONMember(jsonNativesMember, "size"))

                  libName + "-" + NATIVES_CLASSIFIER
                EndIf
              EndIf
            EndIf

            If url = "" And jsonArtifactsMember
              url = GetJSONString(GetJSONMember(jsonArtifactsMember, "url"))
              fileSize = GetJSONInteger(GetJSONMember(jsonArtifactsMember, "size"))
            EndIf
          Else
            jsonUrlMember = GetJSONMember(jsonArrayElement, "url")

            If jsonUrlMember
              url = GetJSONString(jsonUrlMember) + libName + ".jar"
            Else
              url = "https://libraries.minecraft.net/" + libName + ".jar"
            EndIf
          EndIf

          If url <> ""
            WriteStringN(downloadListFile, url + "::" + "libraries/" + libName + ".jar" + "::" + fileSize)
          EndIf
        EndIf

        If Not GetJSONMember(jsonArrayElement, "natives")
          If skipLib = 0
            libsString + workingDirectory + "/libraries/" + libName + ".jar:"
          EndIf
        Else
          If Right(libName, Len(NATIVES_CLASSIFIER)) = NATIVES_CLASSIFIER
            zipFile = OpenPack(#PB_Any, "libraries/" + libName + ".jar")
          Else
            zipFile = OpenPack(#PB_Any, "libraries/" + libName + "-" + NATIVES_CLASSIFIER + ".jar")
          EndIf

          If zipFile
            CreateDirectoryRecursive("versions/" + clientVersion + "/natives")

            If ExaminePack(zipFile)
              While NextPackEntry(zipFile)
                If PackEntryType(zipFile) = #PB_Packer_File
                  packFileName = PackEntryName(zipFile)

                  ; Reject archive entries that escape the natives directory
                  If PathIsSafe(packFileName)
                    If FileSize("versions/" + clientVersion + "/natives/" + packFileName) < 1
                      UncompressPackFile(zipFile, "versions/" + clientVersion + "/natives/" + packFileName)
                    EndIf
                  EndIf
                EndIf
              Wend
            EndIf

            ClosePack(zipFile)
          EndIf
        EndIf
      EndIf
    Next
  EndIf

  FreeJSON(jsonFile)
  FreeArray(libSplit())

  If prepareForDownload = 1 : CloseFile(downloadListFile) : EndIf

  ProcedureReturn libsString
EndProcedure

Procedure DownloadLog(message.s)
  Protected.i file

  file = OpenFile(#PB_Any, workingDirectory + SEPARATOR + "vlauncher_download.log")
  If file
    FileSeek(file, Lof(file), #PB_Absolute)
    WriteStringN(file, Str(ElapsedMilliseconds()) + " " + message)
    CloseFile(file)
  EndIf
EndProcedure

Procedure.s ReadDownloadLine(file.i, *pos.Integer)
  *pos\i = Loc(file)
  ProcedureReturn ReadString(file)
EndProcedure

Procedure downloadFiles(downloadAllFiles.i)
  Protected.i threads = downloadThreadsAmount

  If threads < 1
    threads = 1
  ElseIf threads > 50
    threads = 50
  EndIf

  Protected Dim httpArray.i(threads - 1)
  Protected Dim strings.s(threads - 1)
  Protected Dim retries.i(threads - 1)
  Protected Dim startTime.i(threads - 1)
  Protected Dim lastSize.i(threads - 1)

  Protected.i failedDownloads, linesTotal, lines, allowedRetries = 5
  Protected.i currentDownloads, lastLogTime
  Protected.s string
  Protected.i file, fileSize, requiredSize, i, pos, currentSize
  Protected.i retries

  DeleteFile(workingDirectory + SEPARATOR + "vlauncher_download.log")

  file = ReadFile(#PB_Any, tempDirectory + "vlauncher_download_list.txt")

  If file
    While Eof(file) = 0
      ReadString(file)
      lines + 1
    Wend

    linesTotal = lines

    FileSeek(file, 0)

    downloadLinesTotal = linesTotal
    downloadLinesLeft = lines
    downloadProgress = 0
    PostEvent(#PB_Event_FirstCustomValue)

    If asyncDownload
      While (Eof(file) = 0 Or currentDownloads > 0) And failedDownloads <= 5
        For i = 0 To threads - 1
          If httpArray(i) = 0
            string = ReadString(file)

            If string
              fileSize = FileSize(StringField(string, 2, "::"))
              requiredSize = Val(StringField(string, 3, "::"))

              If (downloadAllFiles = 0 And (fileSize = -1 Or (requiredSize <> 0 And fileSize <> requiredSize))) Or downloadAllFiles = 1
                CreateDirectoryRecursive(GetPathPart(StringField(string, 2, "::")))

                httpArray(i) = ReceiveHTTPFile(StringField(string, 1, "::"), StringField(string, 2, "::"), #PB_HTTP_Asynchronous)
                strings(i) = string
                retries(i) = 0
                startTime(i) = ElapsedMilliseconds()
                lastSize(i) = -1

                DownloadLog("START " + StringField(string, 1, "::") + " -> " + StringField(string, 2, "::"))

                currentDownloads + 1
              Else
                lines - 1
              EndIf
            EndIf
          Else
            currentSize = FileSize(StringField(strings(i), 2, "::"))
            If currentSize <> lastSize(i)
              lastSize(i) = currentSize
              startTime(i) = ElapsedMilliseconds()
            EndIf

            If HTTPProgress(httpArray(i)) = #PB_HTTP_Success
              currentDownloads - 1
              lines - 1

              DownloadLog("DONE  " + strings(i))

              FinishHTTP(httpArray(i))
              httpArray(i) = 0
            ElseIf HTTPProgress(httpArray(i)) = #PB_HTTP_Failed Or ElapsedMilliseconds() - startTime(i) > 30000
              DownloadLog("FAIL  " + strings(i) + " retry=" + Str(retries(i)))

              FinishHTTP(httpArray(i))

              If retries(i) < allowedRetries
                httpArray(i) = ReceiveHTTPFile(StringField(strings(i), 1, "::"), StringField(strings(i), 2, "::"), #PB_HTTP_Asynchronous)
                retries(i) + 1
                startTime(i) = ElapsedMilliseconds()
                lastSize(i) = -1
              Else
                retries(i) = 0
                httpArray(i) = 0

                DownloadLog("DEAD  " + strings(i))

                failedDownloads + 1
                currentDownloads - 1
                lines - 1
              EndIf
            EndIf
          EndIf
        Next

        downloadProgress = linesTotal - lines
        downloadLinesLeft = lines
        PostEvent(#PB_Event_FirstCustomValue)

        If ElapsedMilliseconds() - lastLogTime > 5000
          DownloadLog("HEARTBEAT currentDownloads=" + Str(currentDownloads) + " lines=" + Str(lines))
          lastLogTime = ElapsedMilliseconds()
        EndIf

        Delay(500)
      Wend
    Else
      While Eof(file) = 0
        string = ReadDownloadLine(file, @pos)

        If string
          fileSize = FileSize(StringField(string, 2, "::"))
          requiredSize = Val(StringField(string, 3, "::"))

          If (downloadAllFiles = 0 And (fileSize = -1 Or (requiredSize <> 0 And fileSize <> requiredSize))) Or downloadAllFiles = 1
            CreateDirectoryRecursive(GetPathPart(StringField(string, 2, "::")))

            If ReceiveHTTPFile(StringField(string, 1, "::"), StringField(string, 2, "::"))
              retries = 0
              lines - 1
            Else
              If retries < allowedRetries
                retries + 1
                FileSeek(file, pos, #PB_Absolute)

                Continue
              Else
                failedDownloads = 1

                Break
              EndIf
            EndIf
          Else
            retries = 0
            lines - 1
          EndIf
        EndIf

        downloadProgress = linesTotal - lines
        downloadLinesLeft = lines
        PostEvent(#PB_Event_FirstCustomValue)
      Wend
    EndIf

    downloadLinesLeft = lines
    downloadFailed = failedDownloads
    downloadState = 2
    PostEvent(#PB_Event_FirstCustomValue)

    CloseFile(file)
  Else
    downloadLinesLeft = 0
    downloadFailed = 1
    downloadState = 2
    PostEvent(#PB_Event_FirstCustomValue)
  EndIf

  FreeArray(httpArray())
  FreeArray(strings())
  DeleteFile(tempDirectory + "vlauncher_download_list.txt")
EndProcedure

Procedure progressWindow(clientVersion.s)
  progressWindow = OpenWindow(#PB_Any, #PB_Ignore, #PB_Ignore, 230, 85, "Download progress")

  If progressWindow
    downloadingClientTextGadget = TextGadget(#PB_Any, 5, 5, 220, 20, "Version: " + clientVersion)
    filesLeft = TextGadget(#PB_Any, 5, 25, 220, 20, "Files remaining: unknown")
    progressBar = ProgressBarGadget(#PB_Any, 5, 50, 220, 20, 0, 100, #PB_ProgressBar_Smooth)
    downloadOkButton = ButtonGadget(#PB_Any, 5, 50, 220, 30, "OK")

    HideGadget(downloadOkButton, 1)
  EndIf
EndProcedure

Procedure CreateDirectoryRecursive(path.s)
  Protected.s fullPath, pathElement
  Protected.i i = 1

  Repeat
    pathElement = StringField(path, i, SEPARATOR)
    fullPath + pathElement + SEPARATOR

    CreateDirectory(fullPath)

    i + 1
  Until pathElement = ""
EndProcedure

Procedure ClampWindowSize(window.i, minWidth.i, minHeight.i)
  Protected.i width = WindowWidth(window), height = WindowHeight(window)
  Protected.i newWidth = width, newHeight = height

  If newWidth < minWidth
    newWidth = minWidth
  EndIf

  If newHeight < minHeight
    newHeight = minHeight
  EndIf

  If newWidth <> width Or newHeight <> height
    ResizeWindow(window, #PB_Ignore, #PB_Ignore, newWidth, newHeight)
  EndIf
EndProcedure

; Reject relative paths that escape their target directory
Procedure.i PathIsSafe(relativePath.s)
  Protected.i i
  Protected.s part, normalized

  normalized = ReplaceString(relativePath, "\", "/")

  If Left(normalized, 1) = "/"
    ProcedureReturn 0
  EndIf

  i = 1
  Repeat
    part = StringField(normalized, i, "/")
    If part = ""
      Break
    EndIf
    If part = ".."
      ProcedureReturn 0
    EndIf
    i + 1
  Until part = ""

  ProcedureReturn 1
EndProcedure

Procedure generateProfileJson()
  Protected.s fileName = "launcher_profiles.json"
  Protected.i file
  Protected.i lastProfilesJsonSize = ReadPreferenceInteger("LastProfilesJsonSize", 89)
  Protected.i fileSize = FileSize(fileName)

  If fileSize <= 0
    DeleteFile(fileName)
    file = OpenFile(#PB_Any, fileName)

    If file
      WriteString(file, "{ " + Chr(34) + "profiles" + Chr(34) + ": { " + Chr(34) + "justProfile" + Chr(34) + ": { " + Chr(34) + "name" + Chr(34) + ": " + Chr(34) + "justProfile" + Chr(34) + ", ")
      WriteString(file, Chr(34) + "lastVersionId" + Chr(34) + ": " + Chr(34) + "1.12.2" + Chr(34) + " } } }" + #CRLF$)

      CloseFile(file)
    EndIf
  EndIf

  fileSize = FileSize(fileName)

  If fileSize <> lastProfilesJsonSize
    forceDownloadMissingLibraries = 1
  EndIf

  WritePreferenceInteger("LastProfilesJsonSize", fileSize)
EndProcedure

Procedure.s fileRead(pathToFile.s)
  Protected.i file
  Protected.s fileContent

  file = ReadFile(#PB_Any, pathToFile)

  If file
    Repeat
      fileContent + ReadString(file) + #CRLF$
    Until Eof(file)

    CloseFile(file)
  EndIf

  ProcedureReturn fileContent
EndProcedure

Procedure findJava()
  ClearGadgetItems(javaListGadget)
  DisableGadget(javaListGadget, 0)

  If GetGadgetText(versionsGadget) <> "Versions not found" And Not IsThread(downloadThread)
    DisableGadget(playButton, 0)
  EndIf

  If ReadPreferenceInteger("UseCustomJava", useCustomJavaDefault)
    AddGadgetItem(javaListGadget, -1, "Custom Java enabled in Settings")
    SetGadgetState(javaListGadget, 0)
    DisableGadget(javaListGadget, 1)
  Else
    AddGadgetItem(javaListGadget, -1, "java")
    SetGadgetState(javaListGadget, 0)
  EndIf
EndProcedure

Procedure assetsToResources(assetsIndex.s)
  Protected.i jsonFile, jsonObject, jsonObjectObjects, fileSize
  Protected.s fileHash, fileName

  jsonFile = ParseJSON(#PB_Any, fileRead("assets/indexes/" + assetsIndex + ".json"))

  If jsonFile
    jsonObject = JSONValue(jsonFile)
    jsonObjectObjects = GetJSONMember(jsonObject, "objects")

    If ExamineJSONMembers(jsonObjectObjects)
      While NextJSONMember(jsonObjectObjects)
        fileHash = GetJSONString(GetJSONMember(GetJSONMember(jsonObjectObjects, JSONMemberKey(jsonObjectObjects)), "hash"))
        fileSize = GetJSONInteger(GetJSONMember(GetJSONMember(jsonObjectObjects, JSONMemberKey(jsonObjectObjects)), "size"))
        fileName = JSONMemberKey(jsonObjectObjects)

        ; Reject asset index keys that escape the resources directory
        If PathIsSafe(fileName)
          If FileSize("resources/" + fileName) <> fileSize
            CreateDirectoryRecursive("resources/" + GetPathPart(fileName))
            CopyFile("assets/objects/" + Left(fileHash, 2) + "/" + fileHash, "resources/" + fileName)
          EndIf
        EndIf
      Wend
    EndIf

    FreeJSON(jsonFile)
  EndIf
EndProcedure

Procedure.s removeSpacesFromVersionName(clientVersion.s)
  Protected.s newVersionName = ReplaceString(clientVersion, " ", "-")

  RenameFile("versions/" + clientVersion + "/" + clientVersion + ".jar", "versions/" + clientVersion + "/" + newVersionName + ".jar")
  RenameFile("versions/" + clientVersion + "/" + clientVersion + ".json", "versions/" + clientVersion + "/" + newVersionName + ".json")
  RenameFile("versions/" + clientVersion, "versions/" + newVersionName)

  ProcedureReturn newVersionName
EndProcedure
