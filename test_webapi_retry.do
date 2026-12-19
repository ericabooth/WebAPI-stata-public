*! test_webapi_retry.do -- webapi v0.1.5 retries and skipped polls, run
*! against a local server (test_webapi_flaky_server.py, next to this file)
*! that fails on purpose.  Needs python3 on the PATH; no internet access.
*! Run from the folder that holds both files:  do test_webapi_retry.do
version 16
set varabbrev off
if lower("`c(os)'") == "windows" local PY "python"
else                             local PY "python3"
capture confirm file "test_webapi_flaky_server.py"
if _rc {
    display as error "run this file from the folder that holds test_webapi_flaky_server.py"
    exit 601
}
if lower("`c(os)'") == "windows" shell start /b `PY' test_webapi_flaky_server.py 8767
else                             shell `PY' test_webapi_flaky_server.py 8767 > /dev/null 2>&1 &
sleep 1500
local U "http://127.0.0.1:8767"
* 1 single GET, server fails every 2nd request: first ok
webapi get using "`U'/alt", records("") clear
assert n == 1
* 2 next request (2) fails, retry (3) ok -> note printed, data read
webapi get using "`U'/alt", records("") clear
assert n == 3
* 3 polling with mixed: poll1 req1 ok; poll2 req2,3,4 all fail -> skipped; poll3 req5 ok
webapi get using "`U'/mixed", records("") times(3) clear
assert r(polls) == 3 & r(failed) == 1 & _N == 2 & r(nrows) == 2
assert "`r(http)'" == "200"
levelsof _poll, local(pp)
assert "`pp'" == "1 3"
* 4 all polls fail -> error 198
capture noisily webapi get using "`U'/down", records("") times(2) clear
assert _rc == 198
* 5 POST to a failing path is not re-sent
capture noisily webapi post using "`U'/down", body("{}") records("") clear
assert _rc == 198
* 6 404 is not retried
capture noisily webapi get using "`U'/notfound", records("") clear
assert _rc == 198
* 7 plain polling, no failures: output unchanged
webapi get using "`U'/ok", records("") every(1) times(3) clear
assert r(polls) == 3 & r(failed) == 0 & _N == 3
capture webapi get using "`U'/quit", records("") clear
display "RETRY_TESTS_PASSED"
