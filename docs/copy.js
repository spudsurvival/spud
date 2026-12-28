document.querySelectorAll(".code").forEach(function(d){var b=d.querySelector("button"),c=d.querySelector("code");if(!b)return;
b.addEventListener("click",function(){var t=c.textContent;function done(){b.textContent="Copied!";setTimeout(function(){b.textContent="Copy"},2000)}
if(navigator.clipboard&&window.isSecureContext){navigator.clipboard.writeText(t).then(done,fb)}else fb();
function fb(){var r=document.createRange();r.selectNodeContents(c);var s=getSelection();s.removeAllRanges();s.addRange(r);
try{document.execCommand("copy");done()}catch(e){b.textContent="Select it and copy"}}})});
