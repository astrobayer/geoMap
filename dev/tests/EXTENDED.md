# The extended tier: correctness tests that do not run on every change

Plan 2026-11-29 (D5, D6): every CI job takes 5 minutes or less. The PR tier of
geoMap took 16.3 min on A8 (run 46245187760, 829 points, 846 s of suite) with
the `speed` tier already excluded, and its time was spread over hundreds of
rendering points of one to eight seconds each - no single cut was enough.

**The rule, measured, not chosen per test:** every correctness point that took
**1.2 s or more** in a timed local run of the PR tier (29-Nov-2026, the bridge,
829 points, 628 s; A8 ran the resulting fast tier about 1.5 times slower) leaves the fast tier and
runs here, with its category tags unchanged. Nothing is deleted and no
assertion or tolerance is changed. Run it with `rungeoMapTests("extended")`, or
the `tier` input of the `gates` workflow (`extended`, `all`).

**The exceptions to the rule, each with its reason:**
- `TestIntegration/drawingNeedsNothingButBaseMatlab` (2.2 s) STAYS fast: it is
  the only guard of the base-MATLAB-only rule, and that rule is broken by an
  ordinary edit (`wrapTo180`), not by a rare one.
- `TestStage03_audit/everyCheckFiresOnItsOwnDefect` (5.4 s) STAYS fast: it is
  the audit's self-test as a point, and the PR job no longer calls
  `geoMapAudit()` with its self-test before the runner (the runner audits the
  tree itself, `SelfTest = false`).
- `TestG6_gallery/theSeriesFigureStillRenders` (1.3 s) STAYS fast: both of the
  gallery's points are above 1.2 s, and it keeps the class its one fast point
  (the cheaper of the two).
- `TestStage03_audit/theRealTreeIsClean` (19.6 s) moves although it is a
  contract point: the CI job runs `geoMapAudit()` on the same tree in the same
  session, and that verdict gates the job.
- The realdata points of `TestC1_io` are not listed: their tag takes them out.

Every class keeps at least one fast point. `rungeoMapTests` refuses to run
(`geo:runner:StaleExtendedList`) when a row below names no test in the suite,
so a renamed test cannot slip back into the fast tier unseen, or out of both.

**History.** 2.5.0 set the threshold at 1.5 s (118 points); the job then
took 5 min 43 s on A8 (PR #162: 224 s of suite, and the audit scanned the tree
twice). 2.5.1 drops the second scan and lowers the threshold to 1.2 s (151 points).

| test | local s | tags |
|---|---|---|
| TestC1_io/allFiveGshhgResolutionsParse | 1.3 | reference |
| TestC1_io/theCacheIsTransparent | 2.0 | metamorphic |
| TestD1_elements/aLabelAnchorUnprojectsToTheValueItNames | 1.3 | reference |
| TestD1_elements/aNanHoleShowsTheBackdropBeneathIt | 8.8 | robustness |
| TestD1_elements/aSecondCallReplacesRatherThanDuplicates | 1.5 | contract |
| TestD1_elements/anInsideFrameKeepsEverythingWithinTheDataExtent | 4.6 | contract |
| TestD1_elements/anOpacityOfOnesChangesNothing | 3.7 | metamorphic |
| TestD1_elements/drawOrderDoesNotChangeTheResult | 2.9 | metamorphic |
| TestD1_elements/everyProjectionMeetsTheDensificationCriterion | 20.4 | reference |
| TestD1_elements/graticuleTicksDoNotDependOnTheProjection | 5.3 | metamorphic |
| TestD1_elements/gridCrossesReplaceTheLinesAndNotTheLabels | 1.5 | contract |
| TestD1_elements/labelsReadInTheCoarsestFormThatIsExact | 4.2 | contract |
| TestD1_elements/noTwoLabelsOverlapInAFinishedMap | 1.8 | robustness |
| TestD1_elements/nothingIsDroppedThatDidNotCollide | 3.1 | robustness |
| TestD1_elements/reservingTheBandFirstKeepsTheScaleStill | 3.6 | metamorphic |
| TestD1_elements/theBackdropAndTheOpacityTakeTheSameRollAsTheField | 3.0 | metamorphic |
| TestD1_elements/theCompositeIsTheBlendOnOneCellPixels | 7.0 | precision |
| TestD1_elements/theMaskIsDrawnInOnePlaceHoweverTheGridIsStored | 3.1 | metamorphic |
| TestD1_elements/theThreeIntervalsAreIndependent | 2.4 | contract |
| TestD2_annotations/drawOrderDoesNotChangeTheResult | 2.2 | metamorphic |
| TestD2_annotations/eachCompassWordPutsTheBarInItsOwnCorner | 7.5 | contract |
| TestD2_annotations/noLabelOverlapsTheFrame | 3.2 | robustness |
| TestD2_annotations/noMeridianLabelReachesPastItsOwnAnchor | 3.5 | robustness |
| TestD2_annotations/theBarMeasuresTheDistanceItClaims | 3.9 | reference |
| TestD2_annotations/theGrammarReachesTheBarAndAnOffsetIsATranslation | 2.0 | contract |
| TestD2b_colorbarInset/theBarMakesRoomWithoutResizingTheFigure | 2.9 | contract |
| TestD2b_colorbarInset/theMapKeepsItsTopEdgeAndItsWidth | 3.3 | contract |
| TestD2b_colorbarInset/theStripsColourGridMatchesItsFaceGridInBothOrientations | 5.0 | contract |
| TestD2b_colorbarInset/twoRastersOfOneMapAreIdentical | 1.9 | metamorphic |
| TestD3a_fieldOverlays/aContourLabelUnderAnotherElementIsDroppedNotDrawnOver | 1.3 | contract |
| TestD3a_fieldOverlays/aFixedCountPutsThatManyLabelsOnEveryRun | 1.4 | contract |
| TestD3b_dataOverlays/aHighLevelCallMustNotWipeTheMap | 1.5 | robustness |
| TestD3b_dataOverlays/theKeyIsTheRibbonsOwnScaleMadeVisible | 1.4 | contract |
| TestD4_textStyle/everyRoleScalesWithTheAnnotation | 2.3 | metamorphic |
| TestD4_textStyle/theBasisIsFixedAtTheFirstAskOnAnAxes | 1.3 | metamorphic |
| TestD4_textStyle/theBasisIsTheClosedFormWithFloorAndCap | 3.5 | precision |
| TestD5_pageStyle/declaringTheDefaultPageChangesNoPixel | 3.3 | metamorphic |
| TestD5_pageStyle/theFrontsCanStateThePage | 5.4 | contract |
| TestD5_pageStyle/theInkFollowsThePage | 3.4 | metamorphic |
| TestE0_export/aRasterHasTheRequestedPixelCount | 1.5 | reference |
| TestE0_export/aSeventeenCentimetrePageIsSeventeenCentimetres | 1.8 | reference |
| TestE0_export/aVectorFileCarriesTheMarkersItWasGiven | 2.6 | contract |
| TestE0_export/cropIsADifferentInstrumentAndSaysSo | 1.4 | contract |
| TestE0_export/exportgraphicsAloneGetsAnotherSizeEntirely | 2.2 | reference |
| TestE0_export/gifHasNoPrintDriverSoItGoesTheOtherWay | 1.8 | contract |
| TestE0_export/mapWidthPutsTheMapAtThatWidthOnThePage | 1.2 | contract |
| TestE0_export/markersAtTheGeometryOfPV239StillReachTheFile | 2.4 | robustness |
| TestE0_export/neverIsNeverEvenWhenItCould | 2.1 | contract |
| TestE0_export/repeatedExportsAgreeInEverythingGEOEXPORTCONTROLS | 7.4 | metamorphic |
| TestE0_export/theFigureIsHandedBackUnchanged | 1.2 | robustness |
| TestE0_export/theFirstExportIsTheSamePageIfNotTheSamePixels | 1.3 | metamorphic |
| TestE0_export/theOrderOfABatchDoesNotChangeItsFiles | 2.2 | metamorphic |
| TestE0_export/theThreeUnitsDescribeOnePage | 1.6 | reference |
| TestE0_export/twoMapsExportedAtOneScaleShareOneScale | 2.6 | contract |
| TestE1_map/aCrsStructIsAcceptedAsWellAsAName | 2.4 | contract |
| TestE1_map/aFrontThatFailsLeavesNoFigureBehind | 2.4 | robustness |
| TestE1_map/aRegionOutlineIsDrawnByTheOutlineElement | 2.5 | contract |
| TestE1_map/aStructFieldBeatsTheSharedTypeface | 1.3 | contract |
| TestE1_map/anElementThatNeedsItsDataSaysWhichField | 2.1 | contract |
| TestE1_map/drawingTwiceReplacesRatherThanDuplicates | 1.6 | robustness |
| TestE1_map/everyElementAtOnceStillDraws | 1.6 | robustness |
| TestE1_map/exportingFromTheFrontWritesTheFile | 1.5 | robustness |
| TestE1_map/falseOmitsTrueDrawsAndAStructConfigures | 2.5 | contract |
| TestE1_map/oneCallEqualsTheElementsCalledByHand | 2.3 | reference |
| TestE1_map/theFrontReservesTheFrameBeforeItsFirstConsumer | 2.5 | contract |
| TestE1_map/theOrderOfTheOPTIONSDoesNotChangeTheORDERDRAWN | 2.5 | metamorphic |
| TestE1_map/twoIdenticalCallsGiveIdenticalColours | 2.7 | metamorphic |
| TestE1c_v1Options/aV1CallDrawsAV2Map | 1.2 | robustness |
| TestE2_dataMaps/aFrontIsItsBackdropPlusGeoMapAndNothingElse | 2.0 | metamorphic |
| TestE2_dataMaps/exportingFromAFrontWritesTheFile | 1.2 | robustness |
| TestE2_dataMaps/theAutoExtentContainsEveryPointWithTheDocumentedPad | 2.1 | reference |
| TestE2_dataMaps/theBackgroundCanBeFlatOrYourOwn | 2.0 | robustness |
| TestE2_dataMaps/theExtentHasTheDocumentedPrecedence | 3.0 | contract |
| TestE2_dataMaps/theOrderOfOptionsDoesNotMatter | 2.2 | metamorphic |
| TestE3_series/exportingFromTheFrontWritesTheFile | 1.4 | robustness |
| TestE3_series/theBandsDrawBehindTheSeries | 1.3 | precision |
| TestE3_series/theSeriesDeclaresItsTimeMarksAndNothingByDefault | 2.0 | contract |
| TestE4_panel/aPanelWithNoMapIsNotCorrected | 1.5 | robustness |
| TestE4_panel/aSeatedTileLandsOnItsSeat | 2.3 | contract |
| TestE4_panel/aTileWithNothingBeneathKeepsItsLongitudeLabels | 2.5 | robustness |
| TestE4_panel/aTilesTitleIsThirteenNinthsOfItsLabels | 1.5 | robustness |
| TestE4_panel/allFourTileTypesDispatch | 2.2 | robustness |
| TestE4_panel/differentRegionsKeepTheirOwnLabels | 1.2 | robustness |
| TestE4_panel/everyTileGetsItsOwnFrontsResult | 1.3 | contract |
| TestE4_panel/exportingFromThePanelWritesTheFile | 1.5 | robustness |
| TestE4_panel/interiorTilesDropTheSharedAxis | 1.5 | robustness |
| TestE4_panel/noLabelCollidesAcrossTiles | 1.8 | robustness |
| TestE4_panel/seatedTilesReportTheirRealNeighbours | 2.3 | robustness |
| TestE4_panel/seatingEveryTileAtItsRowMajorIndexChangesNothing | 3.4 | metamorphic |
| TestE4_panel/sharedShadingIsInertWithoutNormalisation | 1.3 | robustness |
| TestE4_panel/theColorbarPolicyIsHonoured | 4.7 | contract |
| TestE4_panel/theLayoutDefaultsToNearlySquare | 1.8 | contract |
| TestE4_panel/theMapTilesHaveEqualPlottedHeights | 1.8 | reference |
| TestE4_panel/theOrderOfTilesDoesNotChangeTheSharedScale | 3.0 | metamorphic |
| TestE4_panel/thePageDoesNotDependOnTheHostsDefaultFigure | 3.1 | metamorphic |
| TestE4_panel/thePageIsRowsByColsOfTheStatedTile | 4.2 | contract |
| TestE4_panel/thePyramidIsCentred | 2.1 | precision |
| TestE4_panel/theSharedBarLeavesTheLayoutOnThePage | 3.6 | robustness |
| TestE4_panel/theSharedBarSitsUnderTheLabelsAndOnThePageMargin | 3.0 | robustness |
| TestE4_panel/theSharedScaleCoversEveryMapsData | 1.5 | reference |
| TestE4_panel/tilesShareOneNormalisationScale | 1.2 | robustness |
| TestE4_panel/twoIdenticalPanelsAgree | 2.9 | metamorphic |
| TestE5_animate/aFrameCanBeAWholePanel | 6.7 | contract |
| TestE5_animate/aFrameDrawnUnderOtherLimitsIsRefused | 2.3 | contract |
| TestE5_animate/aGifReadsBackToExactlyWhatWasAsked | 3.8 | contract |
| TestE5_animate/aNameAndItsCrsDrawTheSameFile | 6.7 | metamorphic |
| TestE5_animate/aPanelFilmRefusedMidFrameLeavesNothing | 2.9 | robustness |
| TestE5_animate/aSouthPolarCrsReachesEveryFrame | 2.3 | contract |
| TestE5_animate/anAviReadsBackFramesRateAndSize | 5.6 | contract |
| TestE5_animate/bridgePayloadsAnimateAndTheirNamesBecomeLabels | 2.5 | robustness |
| TestE5_animate/mp4IsWrittenOrRefusedPerTheMeasuredProfileList | 3.5 | contract |
| TestE5_animate/noFigureSurvivesTheCall | 3.7 | robustness |
| TestE5_animate/oneColourScaleCoversEveryFrameAndEveryTile | 6.5 | contract |
| TestE5_animate/reRenderingAFrameIsByteIdentical | 2.4 | precision |
| TestE5_animate/reRenderingAPanelFrameIsByteIdentical | 6.8 | precision |
| TestE5_animate/reversingTheStackReversesTheFrames | 8.8 | metamorphic |
| TestE5_animate/theCursorStandsAtTheFrameEpoch | 6.5 | contract |
| TestE5_animate/theFrameFcnHookFiresOncePerFrameInOrder | 3.8 | contract |
| TestE5_animate/theFrameIsBuiltOnTheToolboxPageNotTheHostFigure | 8.4 | contract |
| TestE5_animate/theRefusalsNameTheirCauses | 1.7 | contract |
| TestE5_animate/theRendererRepeatsItselfOnThisMachine | 3.6 | contract |
| TestE5_animate/theReportedLimitsAreWhatTheFramesWereDrawnUnder | 4.9 | contract |
| TestE5_animate/theStackWideScaleIsWhatEveryFrameIsDrawnUnder | 5.1 | metamorphic |
| TestE5_animate/theStackWideScaleIsWhatEveryPanelFrameIsDrawnUnder | 7.0 | metamorphic |
| TestE6_gmt/anEmptyFieldStillRenders | 1.5 | robustness |
| TestE6_gmt/gmtWritesThePage | 3.1 | reference |
| TestE6_gmt/thePageIsTheMapsSize | 1.5 | precision |
| TestF2_docbuild/aPageIsWrittenForEveryCatalogueEntry | 1.4 | contract |
| TestF2_docbuild/anEmptyDumpWritesNothing | 1.5 | contract |
| TestF2_docbuild/buildingIntoAMissingFolderCreatesIt | 1.5 | robustness |
| TestF2_docbuild/buildingTwiceGivesTheSameBytes | 4.1 | metamorphic |
| TestF2_docbuild/everyDocumentedArgumentIsRenderedInTheArtefact | 1.3 | reference |
| TestF2_docbuild/everyExampleInTheManualParses | 1.6 | robustness |
| TestF2_docbuild/everyGroupHeadingSurvivesIntoTheArtefact | 1.4 | reference |
| TestF2_docbuild/everySectionTheParserNeedsIsPresent | 1.3 | reference |
| TestF2_docbuild/noEntryAbsorbedTheHeadingBelowIt | 1.3 | reference |
| TestF2_docbuild/theCompletenessCounterDiscriminates | 1.5 | robustness |
| TestF2_docbuild/theHelpDumpIsTheSameParseAsThePages | 1.8 | contract |
| TestF2_docbuild/theIndexAndTheTocAreWrittenTogether | 1.3 | contract |
| TestF2_docbuild/theProjectionGuideStatesTheSphericalCaveat | 1.3 | contract |
| TestF2_docbuild/theSyncGateCatchesAStalePage | 41.4 | robustness |
| TestF2_docbuild/thereAreNoBrokenCrossReferences | 1.3 | reference |
| TestG2_axesRect/oneBatchedCallEqualsThreeSingleCalls | 1.9 | vectorisation |
| TestG2_axesRect/theAxesIsNotChangedByBeingMeasured | 1.8 | contract |
| TestG6_gallery/theSingleMapStillRenders | 1.9 | contract |
| TestIntegration/aGraceStyleFigureExportsAPdf | 2.4 | robustness |
| TestIntegration/composedEqualsFront | 1.9 | reference |
| TestIntegration/serialEqualsParallel | 21.1 | metamorphic |
| TestIntegration/thePackageClosureNeverLeavesThePackage | 4.4 | contract |
| TestStage03_audit/theRealTreeIsClean | 19.6 | contract |
| TestStage0_instruments/theIntervalIsWilsonAndNotTheNormalApproximation | 3.7 | precision |

151 points, 512.4 s of the local run.
