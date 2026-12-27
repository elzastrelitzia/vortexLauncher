EnableExplicit
; Built via build.sh (concatenates src/core.pb); not standalone.

Global.s tempDirectory = GetTemporaryDirectory()
Global.s workingDirectory
Global.s SEPARATOR = "/"
Global.s NATIVES_CLASSIFIER = "natives-linux"
Global.s DEFAULT_JAVA = "/usr/bin/java"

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
Global.s wrapperCmd

Define *FileBuffer
Define.i Event, font, ramGadget, nameGadget, javaPathGadget, argsGadget, downloadButton, settingsButton, launcherVersionGadget, launcherAuthorGadget
Define.i saveLaunchString, versionsTypeGadget, saveLaunchStringGadget, launchStringFile, inheritsJsonObject, jsonInheritsArgumentsModernMember
Define.i argsTextGadget, javaBinaryPathTextGadget, downloadThreadsTextGadget, downloadAllFilesGadget
Define.i gadgetsWidth, gadgetsHeight, gadgetsIndent, windowWidth, windowHeight, settingsWidth
Define.i listOfFiles, jsonFile, jsonObject, jsonObjectObjects, fileSize, jsonJarMember, jsonArgumentsArray, jsonArrayElement, inheritsJson, clientSize
Define.i releaseTimeMember, releaseTime, jsonJvmArray, loggingMember, loggingClientMember, loggingFileMember, logConfSize

Define.s playerName, ramAmount, clientVersion, javaBinaryPath, fullLaunchString, assetsIndex, clientUrl, fileHash, versionToDownload
Define.s clientMainClass, clientArguments, inheritsClientJar, customLaunchArguments, clientJarFile, nativesPath, librariesString
Define.s uuid, jvmArguments, logConfId, logConfUrl, logConfArgument

Define.i downloadMissingLibraries, jsonArgumentsMember, jsonArgumentsModernMember, jsonInheritsFromMember
Define.i downloadMissingLibrariesGadget, downloadThreadsGadget, asyncDownloadGadget, saveSettingsButton, useCustomJavaGadget, useCustomParamsGadget, keepLauncherOpenGadget
Define.i wrapperGadget
Define.i wrapperTextGadget, wrapperEnd, launchResult
Define.s wrapperPath, wrapperArgs
Define.i i

Define.s playerNameDefault = "PlayerName", ramAmountDefault = "2500"
Define.s customLaunchArgumentsDefault = "-Xss1M -XX:+UnlockExperimentalVMOptions -XX:+UseG1GC -XX:G1NewSizePercent=20 -XX:G1ReservePercent=20 -XX:MaxGCPauseMillis=50 -XX:G1HeapRegionSize=32M"
Define.s customOldLaunchArgumentsDefault = "-XX:+UseConcMarkSweepGC -XX:+CMSIncrementalMode -XX:-UseAdaptiveSizePolicy -Xmn128M"
Define.i downloadThreadsAmountDefault = 20
Define.i asyncDownloadDefault = 1
Define.i downloadMissingLibrariesDefault = 1
Define.i downloadAllFilesDefault = 0
Define.i versionsTypeDefault = 0
Define.i saveLaunchStringDefault = 0
Define.i useCustomParamsDefault = 0
Define.i keepLauncherOpenDefault = 0
Global.i useCustomJavaDefault = 0
Global.s javaBinaryPathDefault = DEFAULT_JAVA
Global.s wrapperDefault = ""

Define.s launcherVersion = "1.1.20"
Define.s launcherDeveloper = "Kron4ek"

Declare assetsToResources(assetsIndex.s)
Declare findJava()
Declare progressWindow(clientVersion.s)
Declare findInstalledVersions()
Declare downloadFiles(downloadAllFiles.i)
Declare CreateDirectoryRecursive(path.s)
Declare ClampWindowSize(window.i, minWidth.i, minHeight.i)
Declare generateProfileJson()
Declare.s parseVersionsManifest(versionType.i = 0, getClientJarUrl.i = 0, clientVersion.s = "")
Declare.s parseLibraries(clientVersion.s, prepareForDownload.i = 0, librariesString.s = "")
Declare.s fileRead(pathToFile.s)
Declare.s removeSpacesFromVersionName(clientVersion.s)

workingDirectory = RTrim(GetPathPart(ProgramFilename()), "/")

SetCurrentDirectory(workingDirectory)
OpenPreferences("vortex_launcher.conf")

downloadThreadsAmount = ReadPreferenceInteger("DownloadThreads", downloadThreadsAmountDefault)
asyncDownload = ReadPreferenceInteger("AsyncDownload", asyncDownloadDefault)

DeleteFile(tempDirectory + "vlauncher_download_list.txt")

RemoveEnvironmentVariable("_JAVA_OPTIONS")

windowWidth = 380
windowHeight = 360

If OpenWindow(0, #PB_Ignore, #PB_Ignore, windowWidth, windowHeight, "Vortex Minecraft Launcher", #PB_Window_SizeGadget)

  gadgetsWidth = windowWidth - 20
  gadgetsHeight = 32
  gadgetsIndent = 10

  nameGadget = StringGadget(#PB_Any, gadgetsIndent, 8, gadgetsWidth, gadgetsHeight, ReadPreferenceString("Name", playerNameDefault))
  SetGadgetAttribute(nameGadget, #PB_String_MaximumLength, 16)

  ramGadget = StringGadget(#PB_Any, gadgetsIndent, 48, gadgetsWidth, gadgetsHeight, ReadPreferenceString("Ram", ramAmountDefault), #PB_String_Numeric)
  GadgetToolTip(ramGadget, "Amount (megabytes) of memory to allocate for Minecraft")
  SetGadgetAttribute(ramGadget, #PB_String_MaximumLength, 6)

  versionsGadget = ComboBoxGadget(#PB_Any, gadgetsIndent, 92, gadgetsWidth, gadgetsHeight)
  javaListGadget = ComboBoxGadget(#PB_Any, gadgetsIndent, 136, gadgetsWidth, gadgetsHeight)

  playButton = ButtonGadget(#PB_Any, gadgetsIndent, 184, gadgetsWidth, gadgetsHeight + 6, "Play")
  downloadButton = ButtonGadget(#PB_Any, gadgetsIndent, 236, gadgetsWidth, gadgetsHeight + 6, "Downloader")
  settingsButton = ButtonGadget(#PB_Any, gadgetsIndent, 288, gadgetsWidth, gadgetsHeight + 6, "Settings")

  If LoadFont(0, "Arial", 12, #PB_Font_Bold)
    SetGadgetFont(playButton, FontID(0))
    SetGadgetFont(downloadButton, FontID(0))
    SetGadgetFont(settingsButton, FontID(0))
  EndIf

  launcherAuthorGadget = TextGadget(#PB_Any, 2, windowHeight - 14, 70, 20, "by " + launcherDeveloper)
  launcherVersionGadget = TextGadget(#PB_Any, windowWidth - 37, windowHeight - 14, 50, 20, "v" + launcherVersion)
  If LoadFont(1, "Arial", 9)
    font = FontID(1) : SetGadgetFont(launcherAuthorGadget, font) : SetGadgetFont(launcherVersionGadget, font)
  EndIf

  findInstalledVersions()
  findJava()

  Repeat
    Event = WaitWindowEvent()

    If Event = #PB_Event_FirstCustomValue
      If downloadState = 1
        If IsGadget(progressBar)
          SetGadgetAttribute(progressBar, #PB_ProgressBar_Maximum, downloadLinesTotal)
          SetGadgetState(progressBar, downloadProgress)
        EndIf
        If IsGadget(filesLeft)
          SetGadgetText(filesLeft, "Files remaining: " + Str(downloadLinesLeft))
        EndIf
      ElseIf downloadState = 2
        If downloadFailed
          If IsGadget(filesLeft) : SetGadgetText(filesLeft, "Download failed! " + Str(downloadLinesLeft) + " files left.") : EndIf
        Else
          If IsGadget(filesLeft) : SetGadgetText(filesLeft, "Download complete!") : EndIf
        EndIf

        If IsGadget(progressBar) : HideGadget(progressBar, 1) : EndIf
        If IsGadget(downloadOkButton) : HideGadget(downloadOkButton, 0) : EndIf

        ClearGadgetItems(versionsGadget)
        findInstalledVersions()

        downloadState = 0
      EndIf
    EndIf

    If Event = #PB_Event_Gadget
      Select EventGadget()
        Case playButton
          ramAmount = GetGadgetText(ramGadget)
          clientVersion = GetGadgetText(versionsGadget)
          playerName = GetGadgetText(nameGadget)
          javaBinaryPath = GetGadgetText(javaListGadget)
          downloadMissingLibraries = ReadPreferenceInteger("DownloadMissingLibs", downloadMissingLibrariesDefault)
          librariesString = ""
          clientArguments = ""
          jvmArguments = ""
          logConfArgument = ""

          If FindString(clientVersion, " ")
            clientVersion = removeSpacesFromVersionName(clientVersion)
          EndIf

          If forceDownloadMissingLibraries
            downloadMissingLibraries = 1
          EndIf

          If FindString(playerName, " ")
            playerName = ReplaceString(playerName, " ", "")
          EndIf

          If ReadPreferenceInteger("UseCustomJava", useCustomJavaDefault)
            javaBinaryPath = ReadPreferenceString("JavaPath", javaBinaryPathDefault)
          EndIf

          If ramAmount And Len(playerName) >= 3
            If Val(ramAmount) < 350
              ramAmount = "350"

              MessageRequester("Warning", "You allocated too low amount of memory!" + #CRLF$ + #CRLF$ + "Allocated memory set to 350 MB to prevent crashes.")
            EndIf

            WritePreferenceString("Name", playerName)
            WritePreferenceString("Ram", ramAmount)
            WritePreferenceString("ChosenVer", clientVersion)

            If RunProgram(javaBinaryPath, "-version", workingDirectory)
              jsonFile = ParseJSON(#PB_Any, fileRead("versions/" + clientVersion + "/" + clientVersion + ".json"))

              If jsonFile
                clientJarFile = "versions/" + clientVersion + "/" + clientVersion + ".jar"
                nativesPath = "versions/" + clientVersion + "/natives"

                jsonObject = JSONValue(jsonFile)

                jsonJarMember = GetJSONMember(jsonObject, "jar")
                jsonInheritsFromMember = GetJSONMember(jsonObject, "inheritsFrom")

                If jsonInheritsFromMember Or jsonJarMember
                  If jsonInheritsFromMember
                    inheritsClientJar = GetJSONString(jsonInheritsFromMember)
                  Else
                    inheritsClientJar = GetJSONString(jsonJarMember)
                  EndIf

                  If FileSize(clientJarFile) < 1 And FileSize("versions/" + inheritsClientJar + "/" + inheritsClientJar + ".jar") > 0
                    CopyFile("versions/" + inheritsClientJar + "/" + inheritsClientJar + ".jar", clientJarFile)
                  EndIf

                  nativesPath = "versions/" + inheritsClientJar + "/natives"
                EndIf

                releaseTimeMember = GetJSONMember(jsonObject, "releaseTime")

                If releaseTimeMember
                  releaseTime = Val(StringField(GetJSONString(releaseTimeMember), 1, "-")) * 365 + Val(StringField(GetJSONString(releaseTimeMember), 2, "-")) * 30
                EndIf

                jsonArgumentsMember = GetJSONMember(jsonObject, "minecraftArguments")
                jsonArgumentsModernMember = GetJSONMember(jsonObject, "arguments")

                If jsonArgumentsMember
                  clientArguments = GetJSONString(jsonArgumentsMember)
                ElseIf jsonArgumentsModernMember
                  jsonArgumentsArray = GetJSONMember(jsonArgumentsModernMember, "game")
                  jsonJvmArray = GetJSONMember(jsonArgumentsModernMember, "jvm")

                  For i = 0 To JSONArraySize(jsonArgumentsArray) - 1
                    jsonArrayElement = GetJSONElement(jsonArgumentsArray, i)

                    If JSONType(jsonArrayElement) = #PB_JSON_String
                      clientArguments + " " + GetJSONString(jsonArrayElement) + " "
                    EndIf
                  Next

                  If jsonJvmArray
                    For i = 0 To JSONArraySize(jsonJvmArray) - 1
                      jsonArrayElement = GetJSONElement(jsonJvmArray, i)

                      If JSONType(jsonArrayElement) = #PB_JSON_String
                        jvmArguments + " " + Chr(34) + GetJSONString(jsonArrayElement) + Chr(34) + " "
                      EndIf
                    Next
                  EndIf
                EndIf

                If FileSize(clientJarFile) > 0
                  librariesString + parseLibraries(clientVersion, downloadMissingLibraries)

                  If jsonInheritsFromMember
                    inheritsClientJar = GetJSONString(jsonInheritsFromMember)

                    inheritsJson = ParseJSON(#PB_Any, fileRead("versions/" + inheritsClientJar + "/" + inheritsClientJar + ".json"))

                    If inheritsJson
                      inheritsJsonObject = JSONValue(inheritsJson)
                      jsonInheritsArgumentsModernMember = GetJSONMember(inheritsJsonObject, "arguments")

                      If jsonInheritsArgumentsModernMember
                        jsonArgumentsArray = GetJSONMember(jsonInheritsArgumentsModernMember, "game")
                        jsonJvmArray = GetJSONMember(jsonInheritsArgumentsModernMember, "jvm")

                        For i = 0 To JSONArraySize(jsonArgumentsArray) - 1
                          jsonArrayElement = GetJSONElement(jsonArgumentsArray, i)

                          If JSONType(jsonArrayElement) = #PB_JSON_String
                            clientArguments + " " + GetJSONString(jsonArrayElement) + " "
                          EndIf
                        Next

                        If jsonJvmArray
                          For i = 0 To JSONArraySize(jsonJvmArray) - 1
                            jsonArrayElement = GetJSONElement(jsonJvmArray, i)

                            If JSONType(jsonArrayElement) = #PB_JSON_String
                              jvmArguments + " " + Chr(34) + GetJSONString(jsonArrayElement) + Chr(34) + " "
                            EndIf
                          Next
                        EndIf
                      EndIf

                      librariesString + parseLibraries(inheritsClientJar, downloadMissingLibraries, librariesString)
                      assetsIndex = GetJSONString(GetJSONMember(JSONValue(inheritsJson), "assets"))

                      releaseTimeMember = GetJSONMember(inheritsJsonObject, "releaseTime")

                      If releaseTimeMember
                        releaseTime = Val(StringField(GetJSONString(releaseTimeMember), 1, "-")) * 365 + Val(StringField(GetJSONString(releaseTimeMember), 2, "-")) * 30
                      EndIf
                    Else
                      MessageRequester("Error", inheritsClientJar + ".json file is missing!") : Break
                    EndIf
                  Else
                    If GetJSONMember(jsonObject, "assets")
                      assetsIndex = GetJSONString(GetJSONMember(jsonObject, "assets"))
                    ElseIf releaseTime > 0 And releaseTime < 734925
                      assetsIndex = "pre-1.6"
                    Else
                      assetsIndex = "legacy"
                    EndIf
                  EndIf

                  If jsonInheritsFromMember And inheritsJson
                    loggingMember = GetJSONMember(inheritsJsonObject, "logging")
                  Else
                    loggingMember = GetJSONMember(jsonObject, "logging")
                  EndIf

                  If loggingMember
                    loggingClientMember = GetJSONMember(loggingMember, "client")

                    If loggingClientMember
                      loggingFileMember = GetJSONMember(loggingClientMember, "file")

                      If loggingFileMember
                        logConfArgument = "-Dlog4j.configurationFile=assets/log_configs/" + GetJSONString(GetJSONMember(loggingFileMember, "id"))
                      EndIf
                    EndIf
                  EndIf

                  If inheritsJson
                    FreeJSON(inheritsJson)
                  EndIf

                    clientMainClass = GetJSONString(GetJSONMember(jsonObject, "mainClass"))

                    UseMD5Fingerprint()

                    uuid = StringFingerprint("OfflinePlayer:" + playerName, #PB_Cipher_MD5)
                    uuid = Left(uuid, 12) + LCase(Hex(Val("$" + Mid(uuid, 13, 2)) & $0f | $30)) + Mid(uuid, 15, 2) + LCase(Hex(Val("$" + Mid(uuid, 17, 2)) & $3f | $80)) + Right(uuid, 14)

                    If assetsIndex = "pre-1.6" Or assetsIndex = "legacy"
                      assetsToResources(assetsIndex)
                    EndIf

                    If downloadMissingLibraries
                      downloadFiles(0)
                    EndIf

                    If jvmArguments = ""
                      jvmArguments = Chr(34) + "-Djava.library.path=" + nativesPath + Chr(34) + " -cp " + Chr(34) + librariesString + clientJarFile + Chr(34)
                    EndIf

                    If releaseTime > 0 And releaseTime < 736780
                      customLaunchArguments = customOldLaunchArgumentsDefault
                    Else
                      customLaunchArguments = customLaunchArgumentsDefault
                    EndIf

                    If ReadPreferenceInteger("UseCustomParameters", useCustomParamsDefault)
                      customLaunchArguments = ReadPreferenceString("LaunchArguments", customLaunchArgumentsDefault)
                    EndIf

                    fullLaunchString = "-Xmx" + ramAmount + "M " + customLaunchArguments + " -Dlog4j2.formatMsgNoLookups=true " + logConfArgument + " " + jvmArguments + " " + clientMainClass + " " + clientArguments

                    fullLaunchString = ReplaceString(fullLaunchString, "${auth_player_name}", playerName)
                    fullLaunchString = ReplaceString(fullLaunchString, "${version_name}", clientVersion)
                    fullLaunchString = ReplaceString(fullLaunchString, "${game_directory}", Chr(34) + workingDirectory + Chr(34))
                    fullLaunchString = ReplaceString(fullLaunchString, "${assets_root}", "assets")
                    fullLaunchString = ReplaceString(fullLaunchString, "${auth_uuid}", uuid)
                    fullLaunchString = ReplaceString(fullLaunchString, "${auth_access_token}", "00000000000000000000000000000000")
                    fullLaunchString = ReplaceString(fullLaunchString, "${clientid}", "0000")
                    fullLaunchString = ReplaceString(fullLaunchString, "${auth_xuid}", "0000")
                    fullLaunchString = ReplaceString(fullLaunchString, "${user_properties}", "{}")
                    fullLaunchString = ReplaceString(fullLaunchString, "${user_type}", "mojang")
                    fullLaunchString = ReplaceString(fullLaunchString, "${version_type}", "release")
                    fullLaunchString = ReplaceString(fullLaunchString, "${assets_index_name}", assetsIndex)
                    fullLaunchString = ReplaceString(fullLaunchString, "${auth_session}", "00000000000000000000000000000000")

                    fullLaunchString = ReplaceString(fullLaunchString, "${game_assets}", "resources")
                    fullLaunchString = ReplaceString(fullLaunchString, "${classpath}", librariesString + clientJarFile)
                    fullLaunchString = ReplaceString(fullLaunchString, "${library_directory}", "libraries")
                    fullLaunchString = ReplaceString(fullLaunchString, "${classpath_separator}", ":")
                    fullLaunchString = ReplaceString(fullLaunchString, "${natives_directory}", nativesPath)
                    fullLaunchString = ReplaceString(fullLaunchString, Chr(34) + "-Dminecraft.launcher.brand=${launcher_name}" + Chr(34), "")
                    fullLaunchString = ReplaceString(fullLaunchString, Chr(34) + "-Dminecraft.launcher.version=${launcher_version}" + Chr(34), "")

                    wrapperCmd = Trim(ReadPreferenceString("LaunchWrapper", wrapperDefault))
                    If wrapperCmd <> ""
                      If Left(wrapperCmd, 1) = Chr(34)
                        wrapperEnd = FindString(wrapperCmd, Chr(34), 2)
                        If wrapperEnd
                          wrapperPath = Mid(wrapperCmd, 2, wrapperEnd - 2)
                          wrapperArgs = Trim(Mid(wrapperCmd, wrapperEnd + 1))
                        Else
                          wrapperPath = Mid(wrapperCmd, 2)
                          wrapperArgs = ""
                        EndIf
                      Else
                        wrapperPath = StringField(wrapperCmd, 1, " ")
                        wrapperArgs = Trim(Mid(wrapperCmd, Len(wrapperPath) + 1))
                      EndIf

                      If wrapperArgs = ""
                        wrapperArgs = "--"
                      ElseIf Right(wrapperArgs, 2) <> "--"
                        wrapperArgs = wrapperArgs + " --"
                      EndIf

                      launchResult = RunProgram(wrapperPath, wrapperArgs + " " + Chr(34) + javaBinaryPath + Chr(34) + " " + fullLaunchString, workingDirectory)
                    Else
                      launchResult = RunProgram(javaBinaryPath, fullLaunchString, workingDirectory)
                    EndIf

                    saveLaunchString = ReadPreferenceInteger("SaveLaunchString", saveLaunchStringDefault)
                    If saveLaunchString
                      DeleteFile("launch_string.txt")

                      launchStringFile = OpenFile(#PB_Any, "launch_string.txt")
                      fullLaunchString = ReplaceString(fullLaunchString, "  ", " ")
                      WriteString(launchStringFile, Chr(34) + javaBinaryPath + Chr(34) + " " + fullLaunchString)
                      CloseFile(launchStringFile)
                    EndIf

                    If launchResult
                      If Not ReadPreferenceInteger("KeepLauncherOpen", keepLauncherOpenDefault)
                        Break
                      EndIf
                    Else
                      If wrapperCmd <> ""
                        MessageRequester("Error", "Failed to start wrapper: " + wrapperPath)
                      Else
                        MessageRequester("Error", "Failed to start Java: " + javaBinaryPath)
                      EndIf
                    EndIf
                Else
                  MessageRequester("Error", "Client jar file is missing!")
                EndIf

                FreeJSON(jsonFile)
              Else
                MessageRequester("Error", "Client json file is missing!")
              EndIf
            Else
              MessageRequester("Error", "Java not found! Check if Java installed." + #CRLF$ + #CRLF$ + "Or check if path to Java binary is correct.")
            EndIf
          Else
            If playerName = ""
              MessageRequester("Error", "Enter your desired name.")
            ElseIf ramAmount = ""
              MessageRequester("Error", "Enter RAM amount.")
            ElseIf Len(playerName) < 3
              MessageRequester("Error", "Name is too short! Minimum length is 3.")
            EndIf
          EndIf
        Case downloadButton
          *FileBuffer = ReceiveHTTPMemory("https://launchermeta.mojang.com/mc/game/version_manifest.json")
          If *FileBuffer
            If OpenWindow(1, #PB_Ignore, #PB_Ignore, 250, 160, "Client Downloader", #PB_Window_SizeGadget)
              DisableGadget(downloadButton, 1)

              ComboBoxGadget(325, 8, 8, 234, 32)
              versionsDownloadGadget = 325
              CheckBoxGadget(110, 8, 44, 234, 26, "Show all versions")
              versionsTypeGadget = 110
              SetGadgetState(versionsTypeGadget, ReadPreferenceInteger("ShowAllVersions", versionsTypeDefault))
              CheckBoxGadget(817, 8, 76, 234, 26, "Redownload all files")
              downloadAllFilesGadget = 817
              SetGadgetState(downloadAllFilesGadget, ReadPreferenceInteger("RedownloadFiles", downloadAllFilesDefault))
              downloadVersionButton = ButtonGadget(#PB_Any, 8, 112, 234, 34, "Download")

              If IsThread(downloadThread) : DisableGadget(downloadVersionButton, 1) : EndIf

              versionsManifestString = PeekS(*FileBuffer, MemorySize(*FileBuffer), #PB_UTF8)
              FreeMemory(*FileBuffer)

              parseVersionsManifest(GetGadgetState(versionsTypeGadget))
            EndIf
          Else
            MessageRequester("Download Error", "Seems like you have no internet connection")
          EndIf
        Case versionsTypeGadget
          ClearGadgetItems(versionsDownloadGadget)
          parseVersionsManifest(GetGadgetState(versionsTypeGadget))
        Case downloadVersionButton
          versionToDownload = GetGadgetText(versionsDownloadGadget)

          CreateDirectoryRecursive("versions/" + versionToDownload)

          If ReceiveHTTPFile(parseVersionsManifest(GetGadgetState(versionsDownloadGadget), 1, versionToDownload), "versions/" + versionToDownload + "/" + versionToDownload + ".json")
            DeleteFile(tempDirectory + "vlauncher_download_list.txt")
            listOfFiles = OpenFile(#PB_Any, tempDirectory + "vlauncher_download_list.txt")

            jsonFile = ParseJSON(#PB_Any, fileRead("versions/" + versionToDownload + "/" + versionToDownload + ".json"))

            If jsonFile
              jsonObject = JSONValue(jsonFile)

              assetsIndex = GetJSONString(GetJSONMember(jsonObject, "assets"))

              CreateDirectoryRecursive("assets/indexes")
              ReceiveHTTPFile(GetJSONString(GetJSONMember(GetJSONMember(jsonObject, "assetIndex"), "url")), "assets/indexes/" + assetsIndex + ".json")

              loggingMember = GetJSONMember(jsonObject, "logging")

              If loggingMember
                loggingClientMember = GetJSONMember(loggingMember, "client")

                If loggingClientMember
                  loggingFileMember = GetJSONMember(loggingClientMember, "file")

                  If loggingFileMember
                    logConfId = GetJSONString(GetJSONMember(loggingFileMember, "id"))
                    logConfUrl = GetJSONString(GetJSONMember(loggingFileMember, "url"))
                    logConfSize = GetJSONInteger(GetJSONMember(loggingFileMember, "size"))

                    WriteStringN(listOfFiles, logConfUrl + "::" + "assets/log_configs/" + logConfId + "::" + logConfSize)

                    CreateDirectoryRecursive("assets/log_configs")
                  EndIf
                EndIf
              EndIf

              clientUrl = GetJSONString(GetJSONMember(GetJSONMember(GetJSONMember(jsonObject, "downloads"), "client"), "url"))
              clientSize = GetJSONInteger(GetJSONMember(GetJSONMember(GetJSONMember(jsonObject, "downloads"), "client"), "size"))

              WriteStringN(listOfFiles, clientUrl + "::" + "versions/" + versionToDownload + "/" + versionToDownload + ".jar" + "::" + clientSize)

              FreeJSON(jsonFile)
            EndIf

            jsonFile = ParseJSON(#PB_Any, fileRead("assets/indexes/" + assetsIndex + ".json"))

            If jsonFile
              jsonObject = JSONValue(jsonFile)
              jsonObjectObjects = GetJSONMember(jsonObject, "objects")

              If ExamineJSONMembers(jsonObjectObjects)
                While NextJSONMember(jsonObjectObjects)
                  fileHash = GetJSONString(GetJSONMember(GetJSONMember(jsonObjectObjects, JSONMemberKey(jsonObjectObjects)), "hash"))
                  fileSize = GetJSONInteger(GetJSONMember(GetJSONMember(jsonObjectObjects, JSONMemberKey(jsonObjectObjects)), "size"))

                  WriteStringN(listOfFiles, "https://resources.download.minecraft.net/" + Left(fileHash, 2) + "/" + fileHash + "::" + "assets/objects/" + Left(fileHash, 2) + "/" + fileHash + "::" + fileSize)
                Wend
              EndIf

              FreeJSON(jsonFile)
            EndIf

            CloseFile(listOfFiles)

            parseLibraries(versionToDownload, 1)

            downloadState = 1
            downloadProgress = 0
            downloadLinesTotal = 0
            downloadLinesLeft = 0
            downloadFailed = 0

            DisableGadget(playButton, 1)
            DisableGadget(downloadVersionButton, 1)
            progressWindow(versionToDownload)

            downloadThread = CreateThread(@downloadFiles(), GetGadgetState(downloadAllFilesGadget))
          Else
            MessageRequester("Download Error", "Seems like you have no internet connection!")
          EndIf
        Case settingsButton
          DisableGadget(settingsButton, 1)

          If OpenWindow(3, #PB_Ignore, #PB_Ignore, 420, 450, "Vortex Launcher Settings", #PB_Window_SizeGadget)
              settingsWidth = WindowWidth(3) - 20
              argsTextGadget = TextGadget(#PB_Any, 10, 8, 160, 22, "Launch parameters:")
              argsGadget = StringGadget(#PB_Any, 10, 34, settingsWidth, 32, ReadPreferenceString("LaunchArguments", customLaunchArgumentsDefault))
              GadgetToolTip(argsGadget, "These parameters will be used to launch Minecraft")

              wrapperTextGadget = TextGadget(#PB_Any, 10, 70, 90, 25, "Wrapper:")
              wrapperGadget = StringGadget(#PB_Any, 10, 94, settingsWidth, 30, ReadPreferenceString("LaunchWrapper", wrapperDefault))
              GadgetToolTip(wrapperGadget, "Wrapper command (e.g. gamescope -W 1920 -H 1080 --). Quote paths with spaces.")

              javaBinaryPathTextGadget = TextGadget(#PB_Any, 10, 128, 150, 25, "Custom Java path:")
              javaPathGadget = StringGadget(#PB_Any, 10, 152, settingsWidth, 30, ReadPreferenceString("JavaPath", javaBinaryPathDefault))
              GadgetToolTip(javaPathGadget, "Absolute path to Java executable")

              downloadThreadsTextGadget = TextGadget(#PB_Any, 10, 188, 150, 25, "Download threads:")
              downloadThreadsGadget = StringGadget(#PB_Any, 10, 212, settingsWidth, 30, ReadPreferenceString("DownloadThreads", Str(downloadThreadsAmountDefault)), #PB_String_Numeric)
              GadgetToolTip(downloadThreadsGadget, "Higher numbers may speedup downloads on fast internet connection (works only with multi-threads downloads)")
              SetGadgetAttribute(downloadThreadsGadget, #PB_String_MaximumLength, 3)

              CheckBoxGadget(311, 10, 246, settingsWidth, 26, "Fast multithreaded downloading")
              asyncDownloadGadget = 311
              SetGadgetState(asyncDownloadGadget, ReadPreferenceInteger("AsyncDownload", asyncDownloadDefault))

              downloadMissingLibrariesGadget = CheckBoxGadget(#PB_Any, 10, 274, settingsWidth, 26, "Download missing libraries on game start")
              SetGadgetState(downloadMissingLibrariesGadget, ReadPreferenceInteger("DownloadMissingLibs", downloadMissingLibrariesDefault))

              saveLaunchStringGadget = CheckBoxGadget(#PB_Any, 10, 300, settingsWidth, 26, "Save the launch string to a file")
              GadgetToolTip(saveLaunchStringGadget, "The full game launch string will be saved to launch_string.txt")
              SetGadgetState(saveLaunchStringGadget, ReadPreferenceInteger("SaveLaunchString", saveLaunchStringDefault))

              useCustomJavaGadget = CheckBoxGadget(#PB_Any, 10, 326, settingsWidth, 26, "Use custom Java")
              GadgetToolTip(useCustomJavaGadget, "Use custom Java instead of the installed one")
              SetGadgetState(useCustomJavaGadget, ReadPreferenceInteger("UseCustomJava", useCustomJavaDefault))

              CheckBoxGadget(313, 10, 352, settingsWidth, 26, "Use custom launch parameters")
              useCustomParamsGadget = 313
              GadgetToolTip(useCustomParamsGadget, "Set custom parameters to launch the game")
              SetGadgetState(useCustomParamsGadget, ReadPreferenceInteger("UseCustomParameters", useCustomParamsDefault))

              CheckBoxGadget(689, 10, 378, settingsWidth, 26, "Keep the launcher open")
              keepLauncherOpenGadget = 689
              GadgetToolTip(keepLauncherOpenGadget, "Keep the launcher open after launching the game")
              SetGadgetState(keepLauncherOpenGadget, ReadPreferenceInteger("KeepLauncherOpen", keepLauncherOpenDefault))

              saveSettingsButton = ButtonGadget(#PB_Any, 10, 404, settingsWidth, 32, "Save and apply")

              If LoadFont(2, "Arial", 11, #PB_Font_Bold)
                SetGadgetFont(argsTextGadget, FontID(2))
                SetGadgetFont(wrapperTextGadget, FontID(2))
                SetGadgetFont(javaBinaryPathTextGadget, FontID(2))
                SetGadgetFont(downloadThreadsTextGadget, FontID(2))
                SetGadgetFont(asyncDownloadGadget, FontID(2))
                SetGadgetFont(downloadMissingLibrariesGadget, FontID(2))
                SetGadgetFont(saveLaunchStringGadget, FontID(2))
                SetGadgetFont(useCustomJavaGadget, FontID(2))
                SetGadgetFont(useCustomParamsGadget, FontID(2))
                SetGadgetFont(keepLauncherOpenGadget, FontID(2))
                SetGadgetFont(saveSettingsButton, FontID(2))
              EndIf

              DisableGadget(downloadThreadsGadget, Bool(Not GetGadgetState(asyncDownloadGadget)))
              DisableGadget(javaPathGadget, Bool(Not GetGadgetState(useCustomJavaGadget)))
              DisableGadget(argsGadget, Bool(Not GetGadgetState(useCustomParamsGadget)))
          EndIf
        Case useCustomParamsGadget
          DisableGadget(argsGadget, Bool(Not GetGadgetState(useCustomParamsGadget)))
        Case useCustomJavaGadget
          DisableGadget(javaPathGadget, Bool(Not GetGadgetState(useCustomJavaGadget)))
        Case asyncDownloadGadget
          DisableGadget(downloadThreadsGadget, Bool(Not GetGadgetState(asyncDownloadGadget)))
        Case saveSettingsButton
          downloadThreadsAmount = Val(GetGadgetText(downloadThreadsGadget))
          If downloadThreadsAmount < 1
            downloadThreadsAmount = 1
          ElseIf downloadThreadsAmount > 50
            downloadThreadsAmount = 50
          EndIf
          SetGadgetText(downloadThreadsGadget, Str(downloadThreadsAmount))

          WritePreferenceInteger("DownloadMissingLibs", GetGadgetState(downloadMissingLibrariesGadget))
          WritePreferenceInteger("AsyncDownload", GetGadgetState(asyncDownloadGadget))
          WritePreferenceInteger("SaveLaunchString", GetGadgetState(saveLaunchStringGadget))
          WritePreferenceInteger("UseCustomJava", GetGadgetState(useCustomJavaGadget))
          WritePreferenceInteger("UseCustomParameters", GetGadgetState(useCustomParamsGadget))
          WritePreferenceInteger("KeepLauncherOpen", GetGadgetState(keepLauncherOpenGadget))

          WritePreferenceString("LaunchWrapper", GetGadgetText(wrapperGadget))

          If GetGadgetState(useCustomJavaGadget)
            WritePreferenceString("JavaPath", GetGadgetText(javaPathGadget))
          EndIf

          If GetGadgetState(asyncDownloadGadget)
            WritePreferenceString("DownloadThreads", GetGadgetText(downloadThreadsGadget))
          EndIf

          If GetGadgetState(useCustomParamsGadget)
            WritePreferenceString("LaunchArguments", GetGadgetText(argsGadget))
          EndIf

          findJava()

          asyncDownload = GetGadgetState(asyncDownloadGadget)
        Case downloadOkButton
          CloseWindow(progressWindow)
          progressWindow = 0
          downloadingClientTextGadget = 0
          filesLeft = 0
          progressBar = 0
          downloadOkButton = 0

          If IsGadget(playButton) : DisableGadget(playButton, 0) : EndIf
          If IsGadget(downloadVersionButton) : DisableGadget(downloadVersionButton, 0) : EndIf
      EndSelect
    EndIf

    If Event = #PB_Event_CloseWindow
      If EventWindow() = 1
        WritePreferenceInteger("ShowAllVersions", GetGadgetState(versionsTypeGadget))
        WritePreferenceInteger("RedownloadFiles", GetGadgetState(downloadAllFilesGadget))

        CloseWindow(1)
        versionsDownloadGadget = 0
        versionsTypeGadget = 0
        downloadAllFilesGadget = 0
        downloadVersionButton = 0

        DisableGadget(downloadButton, 0)
      ElseIf progressWindow And EventWindow() = progressWindow
        If Not IsThread(downloadThread)
          CloseWindow(progressWindow)
          progressWindow = 0
          downloadingClientTextGadget = 0
          filesLeft = 0
          progressBar = 0
          downloadOkButton = 0

          If IsGadget(playButton) : DisableGadget(playButton, 0) : EndIf
          If IsGadget(downloadVersionButton) : DisableGadget(downloadVersionButton, 0) : EndIf
        Else
          MessageRequester("Download in progress", "Wait for download to complete!")
        EndIf
      ElseIf EventWindow() = 3
        CloseWindow(3)
        argsTextGadget = 0
        argsGadget = 0
        wrapperTextGadget = 0
        wrapperGadget = 0
        javaBinaryPathTextGadget = 0
        javaPathGadget = 0
        downloadThreadsTextGadget = 0
        downloadThreadsGadget = 0
        asyncDownloadGadget = 0
        downloadMissingLibrariesGadget = 0
        saveLaunchStringGadget = 0
        useCustomJavaGadget = 0
        saveSettingsButton = 0
        useCustomParamsGadget = 0
        keepLauncherOpenGadget = 0

        DisableGadget(settingsButton, 0)
      EndIf
    EndIf

    If Event = #PB_Event_SizeWindow And EventWindow() = 0
      ClampWindowSize(0, 380, 360)
      gadgetsWidth = WindowWidth(0) - 20

      ResizeGadget(nameGadget, gadgetsIndent, 8, gadgetsWidth, gadgetsHeight)
      ResizeGadget(ramGadget, gadgetsIndent, 48, gadgetsWidth, gadgetsHeight)
      ResizeGadget(versionsGadget, gadgetsIndent, 92, gadgetsWidth, gadgetsHeight)
      ResizeGadget(javaListGadget, gadgetsIndent, 136, gadgetsWidth, gadgetsHeight)
      ResizeGadget(playButton, gadgetsIndent, 184, gadgetsWidth, gadgetsHeight + 6)
      ResizeGadget(downloadButton, gadgetsIndent, 236, gadgetsWidth, gadgetsHeight + 6)
      ResizeGadget(settingsButton, gadgetsIndent, 288, gadgetsWidth, gadgetsHeight + 6)

      ResizeGadget(launcherAuthorGadget, 2, WindowHeight(0) - 14, 70, 20)
      ResizeGadget(launcherVersionGadget, WindowWidth(0) - 37, WindowHeight(0) - 14, 50, 20)
    EndIf

    If EventWindow() = 1 And Event = #PB_Event_SizeWindow
      ClampWindowSize(1, 250, 160)
      ResizeGadget(versionsDownloadGadget, 8, 8, WindowWidth(1) - 16, 32)
      ResizeGadget(versionsTypeGadget, 8, 44, WindowWidth(1) - 16, 26)
      ResizeGadget(downloadAllFilesGadget, 8, 76, WindowWidth(1) - 16, 26)
      ResizeGadget(downloadVersionButton, 8, WindowHeight(1) - 42, WindowWidth(1) - 16, 34)
    EndIf

    If EventWindow() = 3 And Event = #PB_Event_SizeWindow
      ClampWindowSize(3, 420, 450)
      settingsWidth = WindowWidth(3) - 20
      ResizeGadget(argsGadget, 10, 34, settingsWidth, 32)
      ResizeGadget(wrapperGadget, 10, 94, settingsWidth, 30)
      ResizeGadget(javaPathGadget, 10, 152, settingsWidth, 30)
      ResizeGadget(downloadThreadsGadget, 10, 212, settingsWidth, 30)
      ResizeGadget(asyncDownloadGadget, 10, 246, settingsWidth, 26)
      ResizeGadget(downloadMissingLibrariesGadget, 10, 274, settingsWidth, 26)
      ResizeGadget(saveLaunchStringGadget, 10, 300, settingsWidth, 26)
      ResizeGadget(useCustomJavaGadget, 10, 326, settingsWidth, 26)
      ResizeGadget(useCustomParamsGadget, 10, 352, settingsWidth, 26)
      ResizeGadget(keepLauncherOpenGadget, 10, 378, settingsWidth, 26)
      ResizeGadget(saveSettingsButton, 10, WindowHeight(3) - 46, settingsWidth, 32)
    EndIf

  Until Event = #PB_Event_CloseWindow And EventWindow() = 0

  DeleteFile(tempDirectory + "vlauncher_download_list.txt")
EndIf
