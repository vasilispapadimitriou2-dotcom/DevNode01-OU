(() => {
  const state = document.getElementById("networkState");
  const button = document.getElementById("openPortal");
  const portal = "https://devnode01.papadimitriou.pro";
  button.href = portal;
  function refreshNetworkLabel() {
    // navigator.onLine describes the local network interface state only.
    // It does not certify DNS, TLS or portal availability.
    state.textContent = navigator.onLine ? "NETWORK INTERFACE ONLINE" : "NETWORK NOT DETECTED";
    state.style.color = navigator.onLine ? "#83f5e5" : "#e2bd82";
  }
  window.addEventListener("online", refreshNetworkLabel);
  window.addEventListener("offline", refreshNetworkLabel);
  refreshNetworkLabel();
  button.addEventListener("click", event => {
    event.preventDefault();
    window.location.assign(portal);
  });
})();