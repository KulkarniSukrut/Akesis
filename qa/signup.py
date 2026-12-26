"""Exercise real confirmation mail in the CI runner's disposable Mailpit inbox."""
from html import unescape
import json
import os
import re
import time
import urllib.request as http
import urllib.error
import urllib.parse

root = "http://127.0.0.1:54321"
mail = "http://127.0.0.1:54324/api/v1"
headers = {"Content-Type": "application/json","apikey":os.environ["TEST_KEY"]}
payload = json.dumps(dict(email="sync@example.com", password="Local-test-only-4359")).encode()
with http.urlopen(http.Request(root + "/auth/v1/signup",payload,headers)) as response:
    assert response.status == 200
for _ in range(30):
    messages = json.load(http.urlopen(mail+"/messages"))["messages"]
    if messages:
        break
    time.sleep(1)
assert messages, "No message reached the test mailbox"
message = json.load(http.urlopen(mail+"/message/"+messages[0]["ID"]))
assert message["To"][0]["Address"] == "sync@example.com"
href = unescape(re.search(r'href="([^"]*/verify\?[^"]*)"',message["HTML"]).group(1))
link = urllib.parse.urlparse(href)
assert link.hostname in ("127.0.0.1","localhost")
class StopRedirect(http.HTTPRedirectHandler):
    def redirect_request(self,*args):
        return None
try:
    http.build_opener(StopRedirect).open(root+"/auth/v1/verify?"+link.query)
except urllib.error.HTTPError as err:
    assert err.code in (302,303,307) and 'error=' not in err.headers['Location'], "Confirmation failed"
print("Test email received and signup confirmed")

