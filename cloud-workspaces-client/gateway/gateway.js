(() => {
  const state = document.getElementById("networkState");
  function refreshNetworkLabel() {
    // navigator.onLine describes the local network interface only.
    // It does not certify DNS, TLS or portal availability.
    state.textContent = navigator.onLine ? "NETWORK INTERFACE ONLINE" : "NETWORK NOT DETECTED";
    state.style.color = navigator.onLine ? "#83f5e5" : "#e2bd82";
  }
  window.addEventListener("online", refreshNetworkLabel);
  window.addEventListener("offline", refreshNetworkLabel);
  refreshNetworkLabel();
})();
