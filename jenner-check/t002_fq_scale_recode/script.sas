/* Derived from SAS_Sample_2.sas (miftachowdhury/sas-samples).
   The original reads a parole-officer follow-up questionnaire from an
   .xlsx via PROC IMPORT and a cross-reference SAS dataset via a LIBNAME
   to a redacted directory ("&USEDIFQ", "&USEDIR2"), merges the two on
   po_name, QCs the merge with PROC FREQ, then recodes the Part 1 and
   Part 2 questionnaire items into 1-6 / 1-5 scaled and reverse-scored
   variables and rolls them into summary means. This bundle replaces the
   PROC IMPORT + LIBNAME merge inputs with a small inline mock of the
   already-merged, QC'd extract (fq3 in the original), and drops the
   %SHOWDS01 / sav.&savefile calls, which depend on an undefined local
   macro and a save LIBNAME that don't exist outside the author's
   environment. The Part 1 "views of training" recode (the 7-minus
   reverse score, the FQ_Training mean, the rescale to a 0-3 band) and
   the Part 2 "views of coach" recode (the direct 1-5 scores, the
   per-question and rolled-up means) are the author's own logic,
   unmodified. */

options linesize=256 pagesize=65 nocenter yearcutoff=1935;

/* ---- mock of fq3: the already-merged, QC'd follow-up extract the original builds via PROC IMPORT + LIBNAME merge ---- */
data fq3;
	input po_sampleid po_original l_code $ training_stat
	      P1Q1 P1Q2 P1Q3 P1Q4
	      P2Q1 P2Q2 P2Q3 P2Q4 P2Q5 P2Q6 P2Q7;
	datalines;
1001 1 ST1CITY 1 2 3 2 4 4 5 3 4 4 5 4
1002 1 ST1CITY 1 1 2 1 3 5 5 4 5 4 5 5
1003 1 ST2CITY 1 5 5 4 6 2 3 2 3 2 3 2
1004 1 ST2CITY 0 . . . . 1 2 1 2 1 2 1
1005 1 ST3CITY 1 3 3 3 4 4 4 4 4 4 4 4
;
run;

data fq4;
	set fq3;

	/****** PART 1 QUESTIONS ******/

	*recode Part 1 questions. NOTE: one untrained PO mistakenly answered Part 1 questions;
	if training_stat = 0 then call missing (of P1:);

	/****** VIEWS OF TRAINING ******/
	FQ_UseSkills 		= 7 - P1Q1;
	FQ_UseChangedSupv 	= 7 -  P1Q2;
	FQ_UseJobSkills 	= 7 - P1Q3;
	FQ_UseJobHarder 	= P1Q4*1; /* not reverse coded */

	FQ_Training = mean(of FQ_Use:);

		*Create new variables on 0-3 scale;
		FQ_UseSkills_0_3 		= (FQ_UseSkills-1)*(3/5);
		FQ_UseChangedSupv_0_3 	= (FQ_UseChangedSupv-1)*(3/5);
		FQ_UseJobSkills_0_3 	= (FQ_UseJobSkills-1)*(3/5);
		FQ_UseJobHarder_0_3 	= (FQ_UseJobHarder-1)*(3/5);

		FQ_Training_0_3 = mean(of FQ_UseSkills_0_3 -- FQ_UseJobHarder_0_3);

	label
		FQ_UseSkills 		= 'PART 1 Q1'
		FQ_UseChangedSupv 	= 'PART 1 Q2'
		FQ_UseJobSkills 	= 'PART 1 Q3'
		FQ_UseJobHarder 	= 'PART 1 Q4'
		FQ_Training 		= 'Scale: Positive view of training';

	/****** PART 2 QUESTIONS ******/

	/****** VIEWS OF COACH ******/
	FQCoachEasySched 	= P2Q1*1;
	FQCoachGoodUse 		= P2Q2*1;
	FQCoachUseMeetings 	= P2Q3*1;
	FQCoachUnderstands 	= P2Q4*1;
	FQCoachKnowledgeable 	= P2Q5*1;
	FQCoachComfortable 	= P2Q6*1;
	FQCoachSetGoals 	= P2Q7*1;

	FQCoachALL_AVG 		= mean (of FQCoach:);
	FQCoachUseful_AVG 	= mean (FQCoachGoodUse, FQCoachUseMeetings);
	FQCoachExp_AVG 		= mean (FQCoachUnderstands, FQCoachKnowledgeable);
	FQCoachCollab_AVG 	= mean (FQCoachComfortable, FQCoachSetGoals);

	label
		FQCoachEasySched 	= 'PART 2 Q1'
		FQCoachGoodUse 		= 'PART 2 Q2'
		FQCoachUseMeetings 	= 'PART 2 Q3'
		FQCoachUnderstands 	= 'PART 2 Q4'
		FQCoachKnowledgeable 	= 'PART 2 Q5'
		FQCoachComfortable 	= 'PART 2 Q6'
		FQCoachSetGoals 	= 'PART 2 Q7'
		FQCoachALL_AVG 		= 'Scale: Overall view of coach'
		FQCoachUseful_AVG 	= 'Scale: Usefulness of coaching sessions'
		FQCoachExp_AVG 		= 'Scale: Coach knowledgeability and experience'
		FQCoachCollab_AVG 	= 'Scale: Collaboration and rapport with coach';
run;

proc contents data = fq4;
title1 "PROC CONTENTS of follow-up questionnaire data";
run;

proc freq data = fq4;
	/****** VIEWS OF TRAINING ******/
	tables FQ_UseSkills*P1Q1
	       FQ_UseChangedSupv*P1Q2
	       FQ_UseJobSkills*P1Q3
	       FQ_UseJobHarder*P1Q4 / list missing;
	title1 "Checking creation of variables - positive view of training";
run;

proc print data = fq4;
	var po_sampleid l_code training_stat FQ_Training FQCoachALL_AVG;
	title1 "PROC PRINT of recoded follow-up questionnaire data";
run;

title;
