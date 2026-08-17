/* Derived from SAS_Sample_1.sas (miftachowdhury/sas-samples).
   The original reads two PROC IMPORT csv files from redacted directories
   (MIS system export + participant baseline questionnaire) via LIBNAME
   USE0/USE1/SAV pointing at "[REDACTED DIRECTORY]" paths, then matches
   them by a bracketed placeholder key "[CBO]_ID". Brackets are not legal
   in a SAS variable name, so the placeholder is de-bracketed here to
   CBO_ID -- the same identifier the author's LABEL statements already
   spell out ("CBO ID") -- and the two PROC IMPORTs are replaced with
   small inline DATALINES blocks shaped like the MIS export and the
   questionnaire export the program expects. Every DATA/PROC step below
   -- the numeric-to-character ID conversion, the NODUPKEY sort, the
   MIS/QST match via MERGE + IN=, the ICF and MIS-only exclusions, and
   the straight-lining detector over Q1-Q7 -- is the author's own logic,
   unmodified. */

/* ---- mock MIS export (stands in for the redacted PROC IMPORT of the MIS csv) ---- */
data MIS;
	input CBO_ID Age_At_Enrollment Gender $ Status_Category $;
	datalines;
101 24 F Active
102 31 M Active
103 . F Active
104 29 M Withdrawn
105 45 F Active
106 22 M Active
;
run;

/*Convert CBO ID from numeric to character type*/
DATA MIS_1;
SET MIS;
WHERE CBO_ID NE .; *drop observations with no CBO IDs;

	NewCBO_ID = put(CBO_ID, $5.);
	FORMAT NewCBO_ID $5.;
	LABEL NewCBO_ID = 'CBO ID';
	DROP CBO_ID;
	RENAME NewCBO_ID = CBO_ID;

LABEL
	Age_At_Enrollment 	= 'Age at enrollment in CBO'
	CBO_ID			= 'CBO ID'
	Gender			= 'Gender'
	Status_Category		= 'Status category';

FORMAT CBO_ID $5.;
RUN;

PROC SORT DATA = MIS_1 OUT = MIS_s NODUPKEY DUPOUT = MIS_dups;
	BY CBO_ID;
	TITLE 'Sort MIS data set by CBO ID';
RUN;

PROC PRINT DATA = MIS_dups;
	TITLE 'Print duplicates found in MIS data set';
RUN;

/* ---- mock questionnaire export (stands in for the redacted PROC IMPORT of the baseline questionnaire csv) ---- */
data QST_new;
	input CBO_ID BatchNumber $ ICF_Received Q1 Q2 Q3 Q4 Q5 Q6 Q7;
	datalines;
101 NYC001C 1 3 4 3 4 3 4 3
102 NYC001C 1 2 2 2 2 2 2 2
104 NYC002C 1 1 0 2 1 0 1 0
105 NYC002C 2 4 4 4 4 4 4 4
106 NYC003C 1 3 3 4 3 3 3 4
107 NYC003C 1 0 1 0 0 1 0 1
;
run;

DATA QST_1;
SET QST_new;

	newCBO_ID = put(CBO_ID, $5.);
	FORMAT newCBO_ID $5.;
	LABEL newCBO_ID = 'CBO ID';
	DROP CBO_ID;
	RENAME newCBO_ID = CBO_ID;

RUN;

PROC SORT DATA = QST_1 OUT = QST_s NODUPKEY DUPOUT = QST_dups;
	BY CBO_ID;
	TITLE 'Sort baseline questionnaire set by CBO ID';
RUN;

/*************************************************************************************
 Merge and match each participant questionnaire to the MIS via the CBO ID
**************************************************************************************/

DATA match_check;
	MERGE MIS_s (IN=MISx) QST_s (IN=QSTx);
	BY CBO_ID;
	inMIS = MISx;
	inQST = QSTx;
RUN;

PROC FREQ DATA = match_check;
	TABLE inMIS*inQST/LIST;
	TITLE 'Match baseline questionnaires to MIS records';
RUN;

PROC SORT DATA = match_check OUT = merged;
	 BY BatchNumber ICF_Received;
RUN;

PROC PRINT DATA = merged;
VAR CBO_ID inMIS inQST ICF_Received;
TITLE 'PROC PRINT of sorted merged data set';
RUN;

/*Drop observations found in MIS and not in QST data set*/
DATA merged_1;
	SET merged;
	WHERE inQST = 1;
RUN;

PROC FREQ DATA = merged_1;
	TABLE inMIS*inQST/LIST;
	TITLE 'PROC FREQ of merged data set without MIS-only observations';
RUN;

/*Drop observations with missing consent forms*/
DATA merged_2;
	SET merged_1;
	WHERE ICF_Received = 1;
RUN;

/**********************************************************************************
 Check for straight-lining across the Q1-Q7 section (author's original logic)
**********************************************************************************/

DATA straight_line;
	SET merged_2;
	WHERE inQST = 1;
	KEEP CBO_ID BatchNumber Q1-Q7 straightA;

	IF Q1 = Q2 = Q3 = Q4 = Q5 = Q6 = Q7 THEN straightA = 1;
		ELSE straightA = 0;
RUN;

PROC PRINT DATA = straight_line;
	VAR CBO_ID straightA;
	TITLE 'Print straight-lining by CBO ID';
RUN;

PROC FREQ DATA = straight_line;
	TABLE straightA/LIST;
	TITLE 'Print straight-lining summary';
RUN;

TITLE;
