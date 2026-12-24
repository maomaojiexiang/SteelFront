# (officer VO) 20 officer lines replaced (all 11 language variations) + subtitles on the voice
$ovo='Sound/VO/MP/UK/Operations/Brusilov/MP_Valley/vo_mp_valley_'
Replace-Wave ($ovo+'briefing_attacker_eng_01') 'officer_01.pcm'
# (0.8053) no subtitles on the briefings: the briefing screen does not show them, they only bled onto the end of the loading screen
# Wave-Subs ($ovo+'briefing_attacker_eng_01') @('ID_TARNOPOL_OFF_01_0','ID_TARNOPOL_OFF_01_1','ID_TARNOPOL_OFF_01_2','ID_TARNOPOL_OFF_01_3','ID_TARNOPOL_OFF_01_4','ID_TARNOPOL_OFF_01_5') @(0.25,7.07,7.07,9.13,9.13,14.21,14.21,20.31,20.31,27.79,27.79,30.79)
Replace-Wave ($ovo+'briefing_defender_eng') 'officer_02.pcm'
# (0.8053) no subtitles on the briefings: the briefing screen does not show them, they only bled onto the end of the loading screen
# Wave-Subs ($ovo+'briefing_defender_eng') @('ID_TARNOPOL_OFF_02_0','ID_TARNOPOL_OFF_02_1','ID_TARNOPOL_OFF_02_2','ID_TARNOPOL_OFF_02_3','ID_TARNOPOL_OFF_02_4','ID_TARNOPOL_OFF_02_5') @(0.00,1.76,1.76,7.18,7.18,11.80,11.80,22.42,22.42,27.17,27.17,30.17)
Replace-Wave ($ovo+'eor_loss_first_attacker_eng') 'officer_03.pcm'
Wave-Subs ($ovo+'eor_loss_first_attacker_eng') @('ID_TARNOPOL_OFF_03_0','ID_TARNOPOL_OFF_03_1','ID_TARNOPOL_OFF_03_2') @(0.00,4.34,4.34,7.78,7.78,10.78)
Replace-Wave ($ovo+'eor_loss_second_attacker_eng') 'officer_04.pcm'
Wave-Subs ($ovo+'eor_loss_second_attacker_eng') @('ID_TARNOPOL_OFF_04_0','ID_TARNOPOL_OFF_04_1','ID_TARNOPOL_OFF_04_2','ID_TARNOPOL_OFF_04_3') @(0.00,2.22,2.22,5.31,5.31,7.48,7.48,10.48)
Replace-Wave ($ovo+'eor_loss_third_attacker_eng') 'officer_05.pcm'
Wave-Subs ($ovo+'eor_loss_third_attacker_eng') @('ID_TARNOPOL_OFF_05_0','ID_TARNOPOL_OFF_05_1') @(0.00,5.05,5.05,8.05)
Replace-Wave ($ovo+'eor_loss_fourth_attacker_eng') 'officer_06.pcm'
Wave-Subs ($ovo+'eor_loss_fourth_attacker_eng') @('ID_TARNOPOL_OFF_06_0','ID_TARNOPOL_OFF_06_1') @(0.00,4.13,4.13,7.13)
Replace-Wave ($ovo+'eor_loss_fifth_attacker_eng') 'officer_07.pcm'
Wave-Subs ($ovo+'eor_loss_fifth_attacker_eng') @('ID_TARNOPOL_OFF_07_0','ID_TARNOPOL_OFF_07_1') @(0.00,5.64,5.64,8.64)
Replace-Wave ($ovo+'eor_loss_sixth_attacker_eng') 'officer_08.pcm'
Wave-Subs ($ovo+'eor_loss_sixth_attacker_eng') @('ID_TARNOPOL_OFF_08_0','ID_TARNOPOL_OFF_08_1') @(0.00,3.74,3.74,6.74)
Replace-Wave ($ovo+'eor_loss_lastattempt_attacker_eng_03') 'officer_09.pcm'
Wave-Subs ($ovo+'eor_loss_lastattempt_attacker_eng_03') @('ID_TARNOPOL_OFF_09_0','ID_TARNOPOL_OFF_09_1','ID_TARNOPOL_OFF_09_2') @(0.00,6.09,6.09,8.92,8.92,11.92)
Replace-Wave ($ovo+'eor_loss_final_attacker_eng_03') 'officer_10.pcm'
Wave-Subs ($ovo+'eor_loss_final_attacker_eng_03') @('ID_TARNOPOL_OFF_10_0','ID_TARNOPOL_OFF_10_1','ID_TARNOPOL_OFF_10_2') @(0.00,3.33,3.33,7.21,7.21,10.21)
Replace-Wave ($ovo+'eor_win_attacker_eng_02') 'officer_11.pcm'
Wave-Subs ($ovo+'eor_win_attacker_eng_02') @('ID_TARNOPOL_OFF_11_0','ID_TARNOPOL_OFF_11_1','ID_TARNOPOL_OFF_11_2') @(0.00,1.64,1.64,7.93,7.93,10.93)
Replace-Wave ($ovo+'eor_win_first_defender_eng') 'officer_12.pcm'
Wave-Subs ($ovo+'eor_win_first_defender_eng') @('ID_TARNOPOL_OFF_12_0','ID_TARNOPOL_OFF_12_1','ID_TARNOPOL_OFF_12_2') @(0.00,3.93,3.93,6.71,6.71,9.71)
Replace-Wave ($ovo+'eor_win_second_defender_eng') 'officer_13.pcm'
Wave-Subs ($ovo+'eor_win_second_defender_eng') @('ID_TARNOPOL_OFF_13_0','ID_TARNOPOL_OFF_13_1','ID_TARNOPOL_OFF_13_2') @(0.00,2.87,2.87,5.73,5.73,8.73)
Replace-Wave ($ovo+'eor_win_third_defender_eng') 'officer_14.pcm'
Wave-Subs ($ovo+'eor_win_third_defender_eng') @('ID_TARNOPOL_OFF_14_0','ID_TARNOPOL_OFF_14_1','ID_TARNOPOL_OFF_14_2','ID_TARNOPOL_OFF_14_3') @(0.00,2.15,2.15,3.69,3.69,6.19,6.19,9.19)
Replace-Wave ($ovo+'eor_win_fourth_defender_eng') 'officer_15.pcm'
Wave-Subs ($ovo+'eor_win_fourth_defender_eng') @('ID_TARNOPOL_OFF_15_0','ID_TARNOPOL_OFF_15_1','ID_TARNOPOL_OFF_15_2') @(0.00,1.46,1.46,6.00,6.00,9.00)
Replace-Wave ($ovo+'eor_win_fifth_defender_eng') 'officer_16.pcm'
Wave-Subs ($ovo+'eor_win_fifth_defender_eng') @('ID_TARNOPOL_OFF_16_0','ID_TARNOPOL_OFF_16_1','ID_TARNOPOL_OFF_16_2') @(0.00,3.00,3.00,5.82,5.82,8.82)
Replace-Wave ($ovo+'eor_win_sixth_defender_eng') 'officer_17.pcm'
Wave-Subs ($ovo+'eor_win_sixth_defender_eng') @('ID_TARNOPOL_OFF_17_0','ID_TARNOPOL_OFF_17_1','ID_TARNOPOL_OFF_17_2') @(0.00,1.72,1.72,5.23,5.23,8.23)
Replace-Wave ($ovo+'eor_win_lastattempt_defender_eng_03') 'officer_18.pcm'
Wave-Subs ($ovo+'eor_win_lastattempt_defender_eng_03') @('ID_TARNOPOL_OFF_18_0','ID_TARNOPOL_OFF_18_1','ID_TARNOPOL_OFF_18_2') @(0.00,2.27,2.27,5.75,5.75,8.75)
Replace-Wave ($ovo+'eor_win_final_defender_eng_01') 'officer_19.pcm'
Wave-Subs ($ovo+'eor_win_final_defender_eng_01') @('ID_TARNOPOL_OFF_19_0','ID_TARNOPOL_OFF_19_1','ID_TARNOPOL_OFF_19_2') @(0.00,2.14,2.14,5.39,5.39,8.39)
Replace-Wave ($ovo+'eor_loss_defender_eng_02') 'officer_20.pcm'
Wave-Subs ($ovo+'eor_loss_defender_eng_02') @('ID_TARNOPOL_OFF_20_0','ID_TARNOPOL_OFF_20_1','ID_TARNOPOL_OFF_20_2') @(0.00,1.83,1.83,5.26,5.26,8.26)
# (0.8068) deploy shout (prelaunch): German side = attacker_rus slots (incl. the female _f_ set), Soviet side = defender_aus slots; every language folder that has them
$pv='Sound/VO/MP/{0}/Autotriggers{1}/Prelaunch/vo_mp_valley_prelaunch_'
foreach($lf in 'UK','RU'){Replace-Wave (($pv -f $lf,'')+'attacker_rus_01') 'pre_ger_1.pcm';Replace-Wave (($pv -f $lf,'')+'attacker_rus_02') 'pre_ger_2.pcm';Replace-Wave (($pv -f $lf,'1')+'attacker_rus_f_01') 'pre_ger_1.pcm';Replace-Wave (($pv -f $lf,'1')+'attacker_rus_f_02') 'pre_ger_2.pcm'}
foreach($lf in 'UK','DE'){Replace-Wave (($pv -f $lf,'')+'defender_aus_01') 'pre_sov_1.pcm';Replace-Wave (($pv -f $lf,'')+'defender_aus_02') 'pre_sov_2.pcm'}
