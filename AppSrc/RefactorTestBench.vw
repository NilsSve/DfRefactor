Use Windows.pkg
Use cDbSplitterContainer.pkg
Use Dfenrad.pkg
Use File_dlg.pkg
Use seq_chnl.pkg

Use vwin32fh.pkg
Use cRefactorDbView.pkg
Use cRDCDbSpinForm.pkg
Use cRDCButton.pkg
Use cRDCDbForm.pkg
Use cRDCDbHeaderGroup.pkg
Use cFileNameForm.pkg
Use cRefactorScintillaEditor.pkg

Use cSysFileDataDictionary.dd
Use cFunctionsDataDictionary.dd  
Use cFunctionsADataDictionary.dd
Use cFolderSelHeaDataDictionary.dd
Use cFolderSelDtlDataDictionary.dd
Use TestBenchAnalyze.dg                 // the Analyze button's findings + fix plan

Activate_View Activate_oRefactorTestBench for oRefactorTestBench
Object oRefactorTestBench is a cRefactorDbView
    Set Size to 282 929
    Set Location to 2 7
    Set Label to "Test Bench"
    Set pbAutoActivate to True
    Set Maximize_Icon to True 
    Set pbAcceptDropFiles to True
    Set phoRefactorView of ghoApplication to Self
    
    Object oSysFile_DD is a cSysFileDataDictionary
        // We don't care about data-loss in this view.
        // Note that it won't help to try to set the Data_Loss & Exit_Loss
        // messages because the change_state is embedded into almost
        // every db-class, so one change affects in lots of places.
        Function Should_Save Returns Integer
            Function_Return 0
        End_Function

    End_Object

    Object oFolderSelHea_DD is a cFolderSelHeaDataDictionary
        Set phoFolderSelHeaDD of ghoApplication to Self  
    End_Object

    Object oFolderSelDtl_DD is a cFolderSelDtlDataDictionary
        Set DDO_Server to oFolderSelHea_DD
        Set Constrain_File to FolderSelHea.File_Number
    End_Object

    Object oFunctions_DD is a cFunctionsADataDictionary
        // We are actually just interested in saving the SysFile,
        // as the checkbox "Use selected Functions Only" may have been changed.
        // A Request_Save is send automatically when a new refactoring process starts.
        Procedure Request_Save
            Send Request_Save of oSysFile_DD
        End_Procedure
    End_Object     
    
    Procedure Request_Save
        Send Request_Save of (Main_DD(Self))
        Forward Send Request_Save
    End_Procedure 
    
    Set Main_DD to oFunctions_DD
    Set Server to oFunctions_DD

    Object oSplitterContainer is a cDbSplitterContainer
        Set piSplitterLocation to 498
        
        Object oSplitterContainerChild1 is a cDbSplitterContainerChild
            Set peNeighborhood to nhPublic

            Object oOpenDialog is a OpenDialog
                Set Dialog_Caption to "Select your file compare application of choice"
                Set Filter_String to "Programs|*.exe|Any file|*.*"
            End_Object

            Object oLegacyEditor_tb is a TextBox
                Set Size to 10 74
                Set Location to 4 8
                Set Label to "Legacy Code: (Before)"
                Set FontWeight to fw_Bold
                Set FontPointHeight to 10
            End_Object

            Object oInfo_tb is a TextBox
                Set Size to 10 251
                Set Location to 5 126
                Set Label to "- You can drag && drop a source file from Windows Explorer to this editor object"
            End_Object
        
            Object oLegacyCode_edt is a cRefactorScintillaEditor
                Set Size to 176 484
                Set Location to 17 6
                Set phoEditorEditView to Self
                Set phoEditorLegacy of ghoApplication to (Self)
                // the first source folder: psAppSrcPath is the .sws's whole list (AppSrc;DFUnitTests;... since 2026-12-10)
                Set psCodeFile to (PathAtIndex(phoWorkspace(ghoApplication), psAppSrcPath(phoWorkspace(ghoApplication)), 1) + "\" + CS_LegacyCode)
                
                Property Boolean pbIsFileDropped False
                
                Procedure OnFileDropped String sFileName Boolean bLast
                    Set Value of oLegacyCodeFilename_fm to sFileName 
                    Send LoadFile sFileName 
                    Send Activate
                End_Procedure
                
                // Important: Must be after the object has been paged, else the text won't show
                Procedure Page_Object Boolean bPage
                    String[] asLegacyCode
                    String sFileName                         
                    Handle ho   
                    Integer iLines
                    
                    Forward Send Page_Object bPage
                    If (bPage = True) Begin
                        Get Line_Count to iLines
                        If (iLines > 1) Begin
                            Procedure_Return
                        End
                        Move (oLegacyCodeFilename_fm(Self)) to ho
                        Get psCodeFile of (phoEditorLegacy(ghoApplication)) to sFileName
                        Send LoadFile sFileName   
                        Send OnModified
                    End     
                End_Procedure
            
                Procedure OnModified
                    Integer iLines
                    
                    Forward Send OnModified
                    Get Line_Count to iLines
                    Set Value of oLegacyCode_NoOfLines_fm to iLines                    
                End_Procedure
            
            End_Object

            Object oLegacyCode_NoOfLines_fm is a Form
                Set Size to 10 20
                Set Location to 197 470
                Set Enabled_State to False
                Set Label to "No of Lines:"
                Set Value to "0"
                Set Label_Col_Offset to 0 
                 Set Label_Justification_Mode to JMode_Right
                Set Form_Datatype to 0 
                Set Label_FontWeight to fw_Bold
                Set Label_Row_Offset to 1
                Set FontWeight to fw_Bold
                Set Form_Border to Border_None
                Set peAnchors to anBottomRight
                
                Procedure Set Value Integer iItem String sValue
                    Integer iValue
                    String sFormatString 
                    Move sValue to iValue
                    Move ",#." to sFormatString
                    Move (FormatValue(iValue, sFormatString)) to sValue
                    Forward Set Value to sValue
                End_Procedure

            End_Object
        
            // Analyze (Nils 2026-10-20): the Deep Scan of the Legacy Code file, its findings, and the fix
            // plan's functions selected for Start Refactoring - see TestBenchAnalyze.dg.
            Object oAnalyze_btn is a cRDCButton
                Set Size to 13 99
                Set Location to 195 246
                Set Label to "&Auto Select Functions"  
                Set psImage to "Analyze.ico"
                Set psToolTip to "Analyzes the Legacy Code file, lists what it finds, and selects the corresponding refactor functions."
                Set peAnchors to anBottomLeft

                Procedure OnClick
                    Handle hoEditor
                    String sFile
                    Boolean bChanged bExists
                    Integer iRetval

                    Get phoEditorLegacy of ghoApplication to hoEditor
                    Get psCodeFile of hoEditor to sFile
                    // Analyze reads the file as saved, like Start Refactoring (which copies the saved file).
                    Get Changed_State of hoEditor to bChanged
                    If (bChanged = True) Begin
                        Get YesNoCancel_Box ("The Legacy Code editor has changes that are not saved. Analyze reads the file as saved, like Start Refactoring:\n" + sFile + "\n\nSave the changes first?") to iRetval
                        If (iRetval = MBR_Cancel) ;
                            Procedure_Return
                        If (iRetval = MBR_Yes) ;
                            Send Request_Save of hoEditor
                    End
                    File_Exist sFile bExists
                    If (sFile = "" or bExists = False) Begin
                        Send Info_Box ("There is no saved file to analyze:\n" + sFile)
                        Procedure_Return
                    End
                    Send AnalyzeFile of oTestBenchAnalyze sFile hoEditor oSysFile_DD
                End_Procedure
            End_Object

            Object oSaveFiles_grp is a cRDCDbHeaderGroup
                Set Size to 66 483
                Set Location to 210 7
                Set Label to "Input/Output Files:"
                Set psImage to "InputOutput.ico"
                Set psNote to "Fixed names for input/output files"
                Set psToolTip to "These two file names are used by the TEST-BENCH. The names are fixed and cannot be changed."
                Set peAnchors to anBottomLeftRight

                Object oLegacyCodeFilename_fm is a cFileNameForm
                    Set Size to 13 344
                    Set Location to 28 129
                    Set Label to "Legacy Code (left editor)"
                    Set Label_Col_Offset to 2
                    Set Label_Justification_Mode to JMode_Right
                    Set peAnchors to anBottomLeftRight 
                    Set Label_FontWeight to fw_Bold
                    Set Form_Border to Border_None
                End_Object

                Object oRefactoredCodeFilename_fm is a cFileNameForm
                    Set Size to 13 343
                    Set Location to 43 129
                    Set Label to "Refactored Code (right editor)"
                    Set Label_Col_Offset to 2
                    Set Label_Justification_Mode to JMode_Right
                    Set peAnchors to anBottomLeftRight
                    Set Label_FontWeight to fw_Bold
                    Set Form_Border to Border_None
                End_Object

                Procedure Add_Focus Handle hoParent Returns Integer
                    Forward Send Add_Focus hoParent
                    Set Value of oLegacyCodeFilename_fm     to (psCodeFile(phoEditorLegacy(ghoApplication)))
                    Set Value of oRefactoredCodeFilename_fm to (psCodeFile(phoEditorRefactored(ghoApplication))) 
                End_Procedure                                  
            
            End_Object

        End_Object

        Object oSplitterContainerChild2 is a cDbSplitterContainerChild
            Set peNeighborhood to nhPublic

            Object oLegacyEditor_tb is a TextBox
                Set Size to 10 84
                Set Location to 4 5
                Set Label to "Refactored Code: (After)"
                Set FontWeight to fw_Bold
            End_Object
    
            Object oRefactoredCode_edt is a cRefactorScintillaEditor
                Set Size to 176 418
                Set Location to 17 6
                Delegate Set phoEditor to (Self)
                Set phoEditorRefactored of ghoApplication to (Self)
                Set phoEditor of ghoApplication to (Self)
                // the first source folder: psAppSrcPath is the .sws's whole list (AppSrc;DFUnitTests;... since 2026-12-10)
                Set psCodeFile to (PathAtIndex(phoWorkspace(ghoApplication), psAppSrcPath(phoWorkspace(ghoApplication)), 1) + "\" + CS_RefactoredCode)
                Set pbExternalModifyCheck to False
                 
                Procedure OnModified
                    Integer iLines
                    Get Line_Count to iLines
                    Set Value of oRefactoredCode_NoOfLines_fm to iLines                    
                End_Procedure
                
                Procedure OnFileDropped String sFilename Boolean bLast
                End_Procedure
                
                On_Key Key_Ctrl+Key_E Send Execute of (oErrorLog_ToolItem(ghoCommandBars))
            End_Object

            Object oRefactoredCode_NoOfLines_fm is a Form
                Set Size to 10 20
                Set Location to 197 16
                Set Enabled_State to False
                Set Value to "0"
                Set Form_Datatype to 0 
                Set FontWeight to fw_Bold
                Set Label_Row_Offset to 1
                Set Form_Border to Border_None
                Set peAnchors to anBottomLeft
                
                Procedure Set Value Integer iItem String sValue
                    Integer iValue
                    String sFormatString 
                    Move sValue to iValue
                    Move ",#." to sFormatString
                    Move (FormatValue(iValue, sFormatString)) to sValue
                    Forward Set Value to sValue
                End_Procedure
          
            End_Object

            Object oRefactoredCode_Time_fm is a Form
                Set Size to 10 55
                Set Location to 197 90
                Set Enabled_State to False
                Set Label to "Elapsed Time:"
                Set Label_Col_Offset to 0    
                Set Label_Justification_Mode to JMode_Right
                Set Form_Datatype to Mask_Clock_Window
                Set Label_FontWeight to fw_Bold
                Set FontWeight to fw_Bold
                Set Label_Row_Offset to 1
                Set Form_Border to Border_None
                Set peAnchors to anBottomLeft
            End_Object

            Object oAction_grp is a cRDCDbHeaderGroup
                Set Size to 66 416
                Set Location to 210 6
                Set Label to "Refactor Code"
                Set psImage to "DFRefactor.ico"
                Set psNote to "Apply selected functions"
                Set psToolTip to "Click the 'Start Refactoring!' button to execute selected refactoring functions."
                Set pbUseLargeFontHeight to True
                Set peAnchors to anBottomLeftRight

                Object oNoOfSelectedFunctions_fm is a cRDCDbForm
                    Set Size to 13 30
                    Set Location to 39 111
                    Set Label_Justification_Mode to JMode_Right
                    Set Label to "Selected Functions:"
                    Set psToolTip to "Total number of functions selected."
                    Set Label_Col_Offset to 1
                    Set Label_FontWeight to fw_Bold
                    Set FontWeight to fw_Bold 
                    Set Form_Justification_Mode to Form_DisplayRight
                    Set Enabled_State to False
                    Set Form_Border to Border_None
                    Set peAnchors to anBottomLeft

                    Object oSelectedFunctionsIdleHandler is a cIdleHandler
                        Set pbEnabled to True
                        Procedure OnIdle
                            Integer iSelectedFuncs iTotalFuncs
                            Send Request_Save of oSysFile_DD
                            Get TotalNoSelected    of (Main_DD(Self)) to iSelectedFuncs
                            Get TotalNoOfFunctions of (Main_DD(Self)) to iTotalFuncs
                            Set Value of oNoOfSelectedFunctions_fm to (String(iSelectedFuncs) * "(" + String(iTotalFuncs) + ")")
                        End_Procedure 
                        
                    End_Object

                    Procedure Mouse_Click Integer iWindowNumber Integer iPosition
                        Forward Send Mouse_Click iWindowNumber iPosition 
                        Send Activate_oSelectFunctions_vw
                    End_Procedure
                        
                End_Object

                // As "normal" saving does not work that great with system files in DataFlex,
                // the saving of these two check-boxes are taken care of by the oSelectedFunctionsIdleHandler.
                Object oSysFile_CountSourceLines_cb is a dbCheckBox
                    Entry_Item SysFile.bCountSourceLines
                    Set Server to oSysFile_DD
                    Set Location to 16 144
                    Set Size to 8 109
                    Set Label to "Count Source Lines (only)"   
                    Set psToolTip to (String("This function will tell you how large the workspace is by counting the number of 'real' source lines for all selected folders and file extensions.") + String(CS_CR) + String("Note: It will skip blank or comments lines, and it will not count files generated by the Studio from COM components.") + String(CS_CR) + String(CS_CR) + String("This function needs be run in solitude, all other functions will be ignored."))
                End_Object
    
                Object oReadOnly_cb is a dbCheckbox
                    Entry_Item SysFile.bReadOnly
                    Set Server to oSysFile_DD
                    Set Location to 16 246
                    Set Size to 8 109
                    Set Label to "Read Only"
                    Set peAnchors to anBottomLeft
                    Set psToolTip to "If checked, no changes to the source code will be made - only shows statistics."
                End_Object
    
                Object oRefactor_btn is a cRDCButton
                    Set Size to 30 98
                    Set Location to 30 144
                    Set Label to "Start &Refactoring!"
                    Set Default_State to True
                    Set psToolTip to "Refactors the legacy code from the left editor, then saves it to disk. (Ctrl+F5)"
                    // Note: We use Form_FontWeight instead of FontWeight to _not_ make the object larger
                    // because of the bold font.
                    Set Form_FontWeight to FW_BOLD
                    Set psImage to "Start.ico"
                    Set piImageMarginLeft to 7
                    Set piImageSize to 32
                    Set peAnchors to anBottomLeft
                    
                    Procedure OnClick   
                        Set Value of oRefactoredCode_Time_fm to ""
                        Send StartRefactoreCode of ghoApplication
                        Set Value of oRefactoredCode_Time_fm to (psTotalTime(ghoEngine))
                    End_Procedure 
                    
                    Function IsEnabled Returns Boolean   
                        Function_Return (SysFile.SelectedFunctionTotal > 0 or SysFile.bCountSourceLines = True)
                    End_Function
                
                End_Object

                Object oStartCompareProgram_btn is a cRDCButton
                    Set Size to 30 53
                    Set Location to 30 246
                    Set Label to "Co&mpare Code"
                    Set peAnchors to anBottomLeft
                    Set psImage to "Compare.ico"
                    Set piImageSize to 24
                    Set psToolTip to "Starts the selected compare program and passes the two source files (Ctrl+M). It automatically saves the source files first."
                    Set MultiLineState to True
                
                    Procedure OnClick
                        String sCompareApp
                        Send Execute of (oSave_ToolItem(ghoCommandBars))
                        Move (Trim(SysFile.PathSourceCompareTool)) to sCompareApp 
                        Set psFileCompareApp of ghoApplication to sCompareApp
                        Send CompareFiles of ghoApplication
                    End_Procedure
            
                    Function IsEnabled Returns Boolean
                        Integer iLines
                        Get DocumentLineCount of (phoEditor(Self)) to iLines
                        Function_Return (iLines > 1)
                    End_Function
            
                End_Object

                Object oCompileRefactoredCode_btn is a cRDCButton
                    Set Size to 30 53
                    Set Location to 30 303
                    Set Label to "Test Compile"
                    Set peAnchors to anBottomLeft
                    Set psImage to "CompileProject.ico"  
                    Set piImageSize to 24
                    Set psToolTip to "Compiles a test program (CompiledRefactoredCode.src) where the refactored code file is Use'd. (F5)"
                    Set MultiLineState to True
                
                    Procedure OnClick
                        Send CompileRefactoredCode of ghoApplication
                    End_Procedure  
                    
                    Function IsEnabled Returns Boolean
                        Integer iLines
                        Get DocumentLineCount of (phoEditor(Self)) to iLines
                        Function_Return (iLines > 1)
                    End_Function
            
                End_Object

            End_Object
            
        End_Object

    End_Object

    Procedure MAIN_FUNCTION_CALL
    End_Procedure
    
    // These two messages writes & reads where the splitter should appear,
    // when the program is started.
    Procedure Page_Delete 
        Integer iLocation
        Get piGuiSplitterLocation of oSplitterContainer to iLocation
        Send WriteInteger of ghoApplication CS_Splitters CS_TestBenchViewSplitterPos iLocation
        Forward Send Page_Delete
    End_Procedure 
    
    Procedure Add_Focus Handle hoParent Returns Integer
        Integer iErr iLocation
        
        Forward Get msg_Add_Focus hoParent to iErr
        If (iErr <> 0) Begin
            Procedure_Return    
        End
        Get ReadInteger of ghoApplication CS_Splitters CS_TestBenchViewSplitterPos 498 to iLocation
        If (iLocation <> 0) Begin
            Set piGuiSplitterLocation of oSplitterContainer to iLocation
        End
    End_Procedure

    // DataFlex doesn't "like" DDO's for system files (1-record) very much.
    // This is a little trick to help DataFlex to make the DDO work correctly.
    Procedure Activating
        Send Request_Assign of oSysFile_DD
        Send Refind_Records of oSysFile_DD
    End_Procedure
End_Object

Procedure JumpToSourceLine Integer iLine
    Handle hoEdit
    Move (phoEditorRefactored(ghoApplication)) to hoEdit
    Send Activate_oRefactorTestBench
    Send JumpToSourceLine of hoEdit iLine    
End_Procedure
