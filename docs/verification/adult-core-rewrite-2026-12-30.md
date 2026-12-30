# Adult core rewrite verification - 2026-12-30

## self-test (campaign_v4_acceptance + adult_core_cycle_test)
CAMPAIGN_V4_ACCEPTANCE_PASS checks=38
ADULT_CORE_CHECK PASS capture Mina
ADULT_CORE_CHECK PASS capture story event queued
ADULT_CORE_CHECK PASS capture story event completable
ADULT_CORE_CHECK PASS haru reached 100 via actions
ADULT_CORE_CHECK PASS story event queued: haru_village_girl_01_25
ADULT_CORE_CHECK PASS story event queued: haru_village_girl_01_50
ADULT_CORE_CHECK PASS story event queued: haru_village_girl_01_75
ADULT_CORE_CHECK PASS story event queued: pregnancy_village_girl_01
ADULT_CORE_CHECK PASS pregnancy state at haru 100
ADULT_CORE_CHECK PASS actions blocked while pregnant
ADULT_CORE_CHECK PASS birth event ready after gestation turn
ADULT_CORE_CHECK PASS birth event completes
ADULT_CORE_CHECK PASS force grows by birth count
ADULT_CORE_CHECK PASS Mina birthCount is 2
ADULT_CORE_CHECK PASS totalChildrenBorn tracked
ADULT_CORE_CHECK PASS recovering after birth
ADULT_CORE_CHECK PASS haru reset after birth
ADULT_CORE_CHECK PASS post-birth story event queued
ADULT_CORE_CHECK PASS birth cannot complete twice
ADULT_CORE_CHECK PASS actions blocked during recovery
ADULT_CORE_CHECK PASS recovery turns remaining > 0
ADULT_CORE_CHECK PASS recovery finished after turns
ADULT_CORE_CHECK PASS action works after recovery
ADULT_CORE_CHECK PASS haru accumulates again in second cycle
ADULT_CORE_CYCLE_PASS checks=24 failures=[]
MVP_SELF_TEST_PASS

## full-progression-test
MVP_FULL_PROGRESSION_TEST_BEGIN
FULL_PROGRESSION_NO_DEBUG_API_PASS
FULL_PROGRESSION_ALL_CHARACTERS_PASS count=13
FULL_PROGRESSION_ALL_STAGES_PASS
FULL_PROGRESSION_FINAL_CLEAR_PASS ending=standard
MVP_FULL_PROGRESSION_TEST_PASS turn=28 food=40 goblins=34
