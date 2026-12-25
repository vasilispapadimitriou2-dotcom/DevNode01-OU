(function () {
  "use strict";
  var $ = function (id) { return document.getElementById(id); };
  var toastTimer;
  var inspectedProject = null;
  var activeBuildJob = null;
  var softwareToken = document.querySelector('meta[name="devnode-software-token"]').content;

  function toast(message) {
    var node = $("toast");
    node.textContent = message;
    node.classList.add("visible");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () { node.classList.remove("visible"); }, 3200);
  }

  function showScreen(name) {
    document.querySelectorAll(".screen").forEach(function (node) {
      node.classList.toggle("active", node.id === "screen-" + name);
    });
    document.querySelectorAll("[data-screen]").forEach(function (node) {
      node.classList.toggle("active", node.getAttribute("data-screen") === name);
    });
    if (name === "system") refreshSystem();
    if (name === "apps") loadInstalledApps();
    if (name === "software") loadSoftwareCatalog();
    if (name === "athena") $("chatInput").focus();
  }

  document.querySelectorAll("[data-screen]").forEach(function (node) {
    node.addEventListener("click", function () { showScreen(node.getAttribute("data-screen")); });
  });
  document.querySelectorAll("[data-open-screen]").forEach(function (node) {
    node.addEventListener("click", function () { showScreen(node.getAttribute("data-open-screen")); });
  });
  $("startChat").addEventListener("click", function () { showScreen("athena"); });

  function clock() {
    var now = new Date();
    $("clock").textContent = now.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
  }
  clock();
  setInterval(clock, 1000);

  function createCore(canvas, small) {
    if (!canvas) return null;
    var gl = canvas.getContext("webgl", { alpha: true, antialias: true, powerPreference: "low-power" });
    if (!gl) return null;
    var vertex = "attribute vec2 p;varying vec2 uv;void main(){uv=p*.5+.5;gl_Position=vec4(p,0.,1.);}";
    var fragment = [
      "precision mediump float;varying vec2 uv;uniform vec2 res;uniform float tm;",
      "float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}",
      "mat2 r(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}",
      "void main(){vec2 p=(uv-.5)*2.;p.x*=res.x/res.y;float t=tm;",
      "vec3 col=vec3(.006,.018,.03);float v=1.-smoothstep(.2,1.45,length(p));",
      "vec3 ro=vec3(0.,0.,3.2),rd=normalize(vec3(p,-2.15));",
      "float b=dot(ro,rd),c=dot(ro,ro)-.88*.88,disc=b*b-c;",
      "if(disc>0.){float d=-b-sqrt(disc);vec3 q=ro+rd*d;vec3 n=normalize(q);n.xz=r(t*.16)*n.xz;",
      "float light=max(dot(n,normalize(vec3(-.5,.7,.9))),0.);float fres=pow(1.-max(dot(n,-rd),0.),3.);",
      "float bands=.5+.5*sin(q.y*31.+sin(q.x*9.+t)*1.5+t*1.1);",
      "vec3 sphere=mix(vec3(.015,.16,.25),vec3(.12,.78,.72),bands*.42+light*.37);",
      "sphere+=vec3(.08,.47,.59)*fres*1.5;col=mix(col,sphere,1.);}",
      "float rad=length(p);float ring=exp(-pow((rad-.94)*34.,2.));",
      "float ring2=exp(-pow((rad-1.08)*58.,2.));",
      "col+=vec3(.04,.48,.61)*ring*(.65+.35*sin(t*1.4));col+=vec3(.12,.77,.78)*ring2*.7;",
      "float stars=step(.998,h(floor((uv+vec2(t*.0004,0.))*res*.13)));",
      "col+=vec3(.3,.7,.8)*stars*.5;col*=v;gl_FragColor=vec4(col,1.);}"
    ].join("\n");
    function compile(type, source) {
      var sh = gl.createShader(type);
      gl.shaderSource(sh, source);
      gl.compileShader(sh);
      if (!gl.getShaderParameter(sh, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(sh));
      return sh;
    }
    try {
      var program = gl.createProgram();
      gl.attachShader(program, compile(gl.VERTEX_SHADER, vertex));
      gl.attachShader(program, compile(gl.FRAGMENT_SHADER, fragment));
      gl.linkProgram(program);
      if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
      gl.useProgram(program);
      var buffer = gl.createBuffer();
      gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
      gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1,-1,1,-1,-1,1,1,1]), gl.STATIC_DRAW);
      var loc = gl.getAttribLocation(program, "p");
      gl.enableVertexAttribArray(loc);
      gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
      var resLoc = gl.getUniformLocation(program, "res");
      var timeLoc = gl.getUniformLocation(program, "tm");
      var reduced = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
      var start = performance.now(), last = 0, running = true;
      function draw(now) {
        if (!running) return;
        var active = !canvas.closest(".screen") || canvas.closest(".screen").classList.contains("active");
        if (!document.hidden && active && now-last>(small?55:38)) {
          last = now;
          var ratio = Math.min(window.devicePixelRatio || 1, 1.5);
          var width = Math.max(1, Math.floor(canvas.clientWidth*ratio));
          var height = Math.max(1, Math.floor(canvas.clientHeight*ratio));
          if (canvas.width!==width || canvas.height!==height) { canvas.width=width; canvas.height=height; }
          gl.viewport(0,0,width,height);
          gl.uniform2f(resLoc,width,height);
          gl.uniform1f(timeLoc,reduced?0.35:(now-start)/1000);
          gl.drawArrays(gl.TRIANGLE_STRIP,0,4);
        }
        requestAnimationFrame(draw);
      }
      requestAnimationFrame(draw);
      return {stop:function(){running=false;}};
    } catch (error) {
      console.warn("Athena WebGL effect unavailable:",error);
      return null;
    }
  }

  createCore($("coreCanvas"), false);
  createCore($("voiceCanvas"), true);

  function addBubble(role, content, pending) {
    var empty = document.querySelector(".empty-state");
    if (empty) empty.remove();
    var node = document.createElement("div");
    node.className = "message " + role + (pending ? " pending" : "");
    var label = document.createElement("span");
    label.className = "speaker";
    label.textContent = role === "user" ? "YOU" : "ATHENA · LOCAL";
    var body = document.createElement("span");
    body.textContent = content;
    node.appendChild(label);
    node.appendChild(body);
    $("transcript").appendChild(node);
    $("transcript").scrollTop = $("transcript").scrollHeight;
    return {node:node, body:body};
  }

  function clearTranscript() {
    $("transcript").innerHTML = '<div class="empty-state"><span>✳</span><strong>Ready when you are.</strong><small>Your message is processed by the local model on this PC.</small></div>';
  }
  $("clearTranscript").addEventListener("click", clearTranscript);

  async function sendText(event) {
    event.preventDefault();
    var input = $("chatInput");
    var prompt = input.value.trim();
    if (!prompt) return;
    input.value = "";
    addBubble("user", prompt, false);
    var pending = addBubble("assistant", "Thinking locally…", true);
    $("sendChat").disabled = true;
    $("coreState").textContent = "INFERENCE";
    try {
      var response = await fetch("/api/chat", {
        method:"POST",
        headers:{"Content-Type":"application/json","X-DevNode-Token":softwareToken},
        body:JSON.stringify({prompt:prompt,share_system_snapshot:$("shareTextSystem").checked})
      });
      if (!response.ok) throw new Error(await response.text());
      var result = await response.json();
      pending.body.textContent = result.text || "Athena returned an empty response.";
      pending.node.classList.remove("pending");
      $("coreState").textContent = "READY";
    } catch (error) {
      pending.body.textContent = error.message || "Local inference failed.";
      pending.node.classList.remove("pending");
      $("coreState").textContent = "CHECK MODEL";
      toast(error.message || "Local inference failed.");
    } finally {
      $("sendChat").disabled = false;
      $("transcript").scrollTop = $("transcript").scrollHeight;
      refreshHealth();
    }
  }
  $("chatForm").addEventListener("submit", sendText);

  var voiceRecorder = null;
  var voiceStream = null;
  var voiceChunks = [];
  var voiceTimeout = null;
  var voicePending = false;
  var voiceButton = $("voiceButton");
  var voiceFeedback = $("voiceFeedback");

  function setVoiceFeedback(message, state) {
    voiceFeedback.textContent = message;
    voiceFeedback.classList.toggle("active", state === "active");
    voiceFeedback.classList.toggle("error", state === "error");
  }

  function runVoiceCommand(spokenText) {
    var command = spokenText.toLowerCase()
      .replace(/[^a-z0-9 ]/g, " ")
      .replace(/\\s+/g, " ")
      .trim()
      .replace(/^(hey )?athena\\s*/, "");

    var route = null;
    var label = "";
    if (/^(go to )?(home|overview|dashboard)$/.test(command)) {
      route = "overview"; label = "Opening the DevNode01 dashboard.";
    } else if (/^(open|go to|switch to) (athena|athena assistant|assistant|chat)$/.test(command)) {
      route = "athena"; label = "Opening Athena.";
    } else if (/^(open|go to|show) (system|system center|system status|hardware status)$/.test(command)) {
      route = "system"; label = "Opening System Center.";
    } else if (/^(open|go to|show) (applications|application deck|app deck)$/.test(command)) {
      route = "apps"; label = "Opening Applications.";
    } else if (/^(open|go to|show) (software center|software store)$/.test(command)) {
      route = "software"; label = "Opening Software Center.";
    } else if (/^(refresh|refresh the) (system|system status|system information)$/.test(command)) {
      refreshSystem(); label = "Refreshing system status.";
    } else if (/^(open|go to) (cloud )?workspaces$/.test(command)) {
      label = "Opening DevNode01 Cloud Workspaces.";
      addBubble("user", "🎙 " + spokenText, false);
      addBubble("assistant", label, false);
      window.location.assign("https://workspaces.devnode01.eu");
      return true;
    } else {
      return false;
    }

    showScreen(route);
    addBubble("user", "🎙 " + spokenText, false);
    addBubble("assistant", label, false);
    toast(label);
    return true;
  }

  voiceButton.addEventListener("click", async function () {
    if (voiceRecorder && voiceRecorder.state === "recording") {
      voiceRecorder.stop();
      return;
    }
    if (voicePending) return;
    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia || typeof MediaRecorder === "undefined") {
      setVoiceFeedback("This browser does not support microphone recording.", "error");
      return;
    }

    voiceButton.disabled = true;
    setVoiceFeedback("REQUESTING MICROPHONE PERMISSION…");
    try {
      voiceStream = await navigator.mediaDevices.getUserMedia({
        audio: {channelCount: 1, echoCancellation: true, noiseSuppression: true, autoGainControl: true}
      });
      voiceChunks = [];
      var options = {};
      if (typeof MediaRecorder.isTypeSupported === "function") {
        if (MediaRecorder.isTypeSupported("audio/webm;codecs=opus")) {
          options.mimeType = "audio/webm;codecs=opus";
        } else if (MediaRecorder.isTypeSupported("audio/ogg;codecs=opus")) {
          options.mimeType = "audio/ogg;codecs=opus";
        }
      }
      var recorder = new MediaRecorder(voiceStream, options);
      voiceRecorder = recorder;
      recorder.addEventListener("dataavailable", function (event) {
        if (event.data && event.data.size) voiceChunks.push(event.data);
      });
      recorder.addEventListener("error", function () {
        setVoiceFeedback("Microphone recording failed. Check the microphone and try again.", "error");
        try { recorder.stop(); } catch (_) {}
      });
      recorder.addEventListener("stop", async function () {
        if (voiceTimeout) window.clearTimeout(voiceTimeout);
        voiceTimeout = null;
        if (voiceStream) voiceStream.getTracks().forEach(function (track) { track.stop(); });
        voiceStream = null;
        voiceRecorder = null;
        voiceButton.classList.remove("is-recording");
        voiceButton.textContent = "🎙";
        voiceButton.title = "Start English voice input";
        voiceButton.setAttribute("aria-label", "Start English voice input");

        var blob = new Blob(voiceChunks, {type: recorder.mimeType || "audio/webm"});
        voiceChunks = [];
        if (!blob.size) {
          setVoiceFeedback("No audio was captured. Try again.", "error");
          voiceButton.disabled = false;
          return;
        }

        voicePending = true;
        voiceButton.disabled = true;
        setVoiceFeedback("TRANSCRIBING ENGLISH SPEECH LOCALLY…", "active");
        try {
          var response = await fetch("/api/voice/transcribe", {
            method: "POST",
            headers: {
              "Content-Type": blob.type || "audio/webm",
              "X-DevNode-Token": softwareToken
            },
            body: blob
          });
          var result = await response.json().catch(function () { return {error: "Invalid voice service response."}; });
          if (!response.ok) throw new Error(result.error || ("Voice transcription failed (HTTP " + response.status + ")."));
          if (runVoiceCommand(result.text)) {
            setVoiceFeedback("OFFLINE ENGLISH VOICE COMMAND · " + result.text.toUpperCase(), "active");
          } else {
            $("chatInput").value = result.text;
            await sendText({preventDefault: function () {}});
            setVoiceFeedback("ATHENA RECEIVED · " + result.text.toUpperCase(), "active");
          }
        } catch (error) {
          setVoiceFeedback(error.message || "Offline voice recognition failed.", "error");
          toast(error.message || "Offline voice recognition failed.");
        } finally {
          voicePending = false;
          voiceButton.disabled = false;
        }
      });

      recorder.start(250);
      voiceButton.disabled = false;
      voiceButton.classList.add("is-recording");
      voiceButton.textContent = "■";
      voiceButton.title = "Stop recording";
      voiceButton.setAttribute("aria-label", "Stop English voice recording");
      setVoiceFeedback("LISTENING IN ENGLISH · SPEAK NOW, THEN PRESS STOP", "active");
      voiceTimeout = window.setTimeout(function () {
        if (voiceRecorder && voiceRecorder.state === "recording") voiceRecorder.stop();
      }, 20000);
    } catch (error) {
      if (voiceStream) voiceStream.getTracks().forEach(function (track) { track.stop(); });
      voiceStream = null;
      voiceRecorder = null;
      voiceButton.disabled = false;
      setVoiceFeedback(error.name === "NotAllowedError"
        ? "Microphone permission was denied. Allow microphone access for the local DevNode01 page."
        : (error.message || "Could not start the microphone."), "error");
    }
  });

  function formatSize(bytes) {
    if (!Number.isFinite(bytes) || bytes <= 0) return "—";
    var units=["B","KB","MB","GB","TB"],index=0,size=bytes;
    while(size>=1024&&index<units.length-1){size/=1024;index++;}
    return size.toFixed(index===0?0:1)+" "+units[index];
  }

  async function refreshHealth() {
    try {
      var response = await fetch("/api/health",{cache:"no-store"});
      if (!response.ok) throw new Error("Local AI bridge unavailable");
      var health = await response.json();
      var ready = health.available === true;
      $("globalStatus").textContent = ready ? "ATHENA · OFFLINE MODEL READY" : "ATHENA · MODEL LOADING";
      $("assistantStatus").textContent = ready ? "Llama model ready" : "Loading local model";
      $("assistantHint").textContent = ready ? "Local CPU inference · no Internet needed" : "Model startup can take a little time";
      $("coreMode").textContent = ready ? "OFFLINE INFERENCE READY" : "LOADING MODEL";
      $("coreState").textContent = ready ? "READY" : "LOADING";
      $("modelPulse").style.opacity = ready ? "1" : ".35";
      $("voiceStatus").textContent = ready ? "LOCAL MODEL READY" : "MODEL LOADING";
    } catch (error) {
      $("globalStatus").textContent = "LOCAL AI · UNAVAILABLE";
      $("assistantStatus").textContent = "Local model unavailable";
      $("assistantHint").textContent = "Check llama-server startup log";
    }
  }

  async function refreshSystem() {
    try {
      var response = await fetch("/api/system",{cache:"no-store"});
      if (!response.ok) throw new Error("Local system snapshot unavailable.");
      var data = await response.json();
      $("cpuName").textContent = data.cpu || "Not reported";
      $("memoryValue").textContent = data.memory.total_mb + " MB";
      $("kernelValue").textContent = data.kernel || "Unknown";
      $("networkValue").textContent = data.network.length + " interfaces";
      $("systemCPU").textContent = data.cpu || "Not reported";
      $("systemArch").textContent = "Architecture: " + data.architecture;
      $("systemRAM").textContent = data.memory.total_mb + " MB";
      $("systemMemoryAvailable").textContent = "Available: " + data.memory.available_mb + " MB";
      $("systemKernel").textContent = data.kernel || "Unknown";
      $("networkList").innerHTML = "";
      data.network.forEach(function (item) {
        var row=document.createElement("div");
        row.className="detail-row";
        var name=document.createElement("strong"),state=document.createElement("span"),type=document.createElement("span");
        name.textContent=item.name;state.textContent=item.state;type.textContent="INTERFACE";
        row.appendChild(name);row.appendChild(state);row.appendChild(type);$("networkList").appendChild(row);
      });
      if (!data.network.length) $("networkList").textContent="No interfaces detected.";
      $("storageList").innerHTML="";
      data.storage.forEach(function(item){
        var row=document.createElement("div");
        row.className="detail-row";
        var name=document.createElement("strong"),model=document.createElement("span"),size=document.createElement("span");
        name.textContent=item.name;model.textContent=item.model||formatSize(item.size_bytes);
        size.textContent=(item.removable?"REMOVABLE":"FIXED")+" · "+formatSize(item.size_bytes);
        row.appendChild(name);row.appendChild(model);row.appendChild(size);$("storageList").appendChild(row);
      });
      if (!data.storage.length) $("storageList").textContent="No block devices detected.";

      try {
        var statsResponse = await fetch("/api/stats", {cache:"no-store"});
        if (statsResponse.ok) {
          var stats = await statsResponse.json();
          $("cpuLoadValue").textContent = stats.cpu + "%";
          $("ramUsageValue").textContent = stats.ram + "%";
          $("diskUsageValue").textContent = stats.disk + "%";
          $("temperatureValue").textContent = stats.temp > 0 ? stats.temp + "°C" : "—";
          $("audioValue").textContent = stats.audio.muted ? "Muted" : stats.audio.vol + "%";
          $("wifiValue").textContent = stats.wifi.ssid + (stats.wifi.signal ? " · " + stats.wifi.signal + "%" : "");
        }
      } catch (statsError) {
        $("cpuLoadValue").textContent = "—";
      }
    } catch (error) {
      $("networkList").textContent=error.message;
      $("storageList").textContent="System snapshot unavailable.";
    }
  }

  $("refreshSystem").addEventListener("click",function(){refreshHealth();refreshSystem();});
  $("systemRefresh").addEventListener("click",refreshSystem);


  async function loadInstalledApps() {
    var target = $("installedApps");
    if (!target) return;
    target.replaceChildren();
    try {
      var response = await fetch("/api/apps", {cache:"no-store"});
      if (!response.ok) throw new Error("Installed application list is unavailable.");
      var apps = await response.json();
      if (!apps.length) {
        target.textContent = "No third-party applications have been installed in this Live session yet.";
        return;
      }
      apps.forEach(function(app) {
        var row = document.createElement("div");
        row.className = "installed-app-row";
        var details = document.createElement("div");
        details.className = "installed-app-details";
        var name = document.createElement("strong");
        name.textContent = app.name;
        var meta = document.createElement("small");
        meta.textContent = app.entrypoint + " · " + (app.launch_mode === "terminal" ? "CLI tool" : "Graphical app");
        details.append(name, meta);
        var button = document.createElement("button");
        button.className = "secondary-button";
        button.textContent = "Launch";
        button.addEventListener("click", async function() {
          button.disabled = true;
          try {
            var result = await softwarePost("/api/apps/launch", {slug: app.slug});
            toast(result.name + " launched.");
          } catch (error) {
            toast(error.message || "Application could not be launched.");
          } finally {
            button.disabled = false;
          }
        });
        row.append(details, button);
        target.appendChild(row);
      });
    } catch (error) {
      target.textContent = error.message;
    }
  }

  $("refreshInstalledApps").addEventListener("click", loadInstalledApps);

  async function softwarePost(path, payload) {
    var response = await fetch(path, {
      method: "POST",
      headers: {"Content-Type": "application/json", "X-DevNode-Token": softwareToken},
      body: JSON.stringify(payload)
    });
    var data = await response.json().catch(function(){ return {error:"Invalid server response"}; });
    if (!response.ok) throw new Error(data.error || data.message || ("HTTP " + response.status));
    return data;
  }

  async function loadSoftwareCatalog() {
    try {
      var response = await fetch("/api/software/catalog", {cache:"no-store"});
      if (!response.ok) throw new Error("Software Center is unavailable.");
      var catalog = await response.json();
      var select = $("softwareBuildSystem");
      if (select.options.length <= 1) {
        select.replaceChildren();
        catalog.supported_build_systems.forEach(function(system) {
          var option = document.createElement("option");
          option.value = system;
          option.textContent = system.toUpperCase();
          select.appendChild(option);
        });
      }
      $("softwareStatus").textContent = "Ready. Source builds are limited to " + catalog.source_limit_mb + " MiB per repository and " + catalog.output_limit_mb + " MiB per build.";
    } catch (error) {
      $("softwareStatus").textContent = error.message;
    }
  }

  $("inspectSource").addEventListener("click", async function() {
    var button = $("inspectSource");
    button.disabled = true;
    $("sourceResult").textContent = "Cloning and inspecting the selected GitHub source…";
    $("buildSource").disabled = true;
    $("installSource").disabled = true;
    try {
      var project = await softwarePost("/api/software/inspect", {
        repo_url: $("softwareRepo").value.trim(),
        ref: $("softwareRef").value.trim()
      });
      inspectedProject = project;
      $("sourceResult").textContent =
        project.owner + "/" + project.name + "\nCommit: " + project.commit +
        "\nBuild systems: " + (project.build_systems.join(", ") || "none detected") +
        "\nLicense files: " + (project.license_files.join(", ") || "not detected — review license before building");
      var select = $("softwareBuildSystem");
      select.replaceChildren();
      project.build_systems.forEach(function(system) {
        var option = document.createElement("option");
        option.value = system;
        option.textContent = system.toUpperCase();
        select.appendChild(option);
      });
      select.disabled = project.build_systems.length === 0;
      $("buildSource").disabled = project.build_systems.length === 0 || !$("softwareLicenseConsent").checked;
      if (!project.build_systems.length) $("softwareStatus").textContent = "No supported build manifest detected. Nothing was executed.";
    } catch (error) {
      inspectedProject = null;
      $("sourceResult").textContent = error.message;
      $("softwareStatus").textContent = "Source inspection failed.";
    } finally {
      button.disabled = false;
    }
  });

  $("softwareLicenseConsent").addEventListener("change", function() {
    $("buildSource").disabled = !inspectedProject || !inspectedProject.build_systems.length || !this.checked;
  });

  $("buildSource").addEventListener("click", async function() {
    if (!inspectedProject || !$("softwareLicenseConsent").checked) return;
    $("buildSource").disabled = true;
    $("installSource").disabled = true;
    $("softwareLog").textContent = "Starting isolated build…";
    try {
      var job = await softwarePost("/api/software/build", {
        project_id: inspectedProject.id,
        build_system: $("softwareBuildSystem").value,
        license_reviewed: true
      });
      activeBuildJob = job.id;
      pollSoftwareBuild(job.id);
    } catch (error) {
      $("softwareStatus").textContent = error.message;
      $("buildSource").disabled = false;
    }
  });

  async function pollSoftwareBuild(jobId) {
    try {
      var response = await fetch("/api/software/jobs/" + encodeURIComponent(jobId), {cache:"no-store"});
      var job = await response.json();
      $("softwareStatus").textContent = "Build status: " + job.status;
      $("softwareLog").textContent = job.log || job.error || "Build running…";
      if (job.status === "building") {
        setTimeout(function(){ pollSoftwareBuild(jobId); }, 1500);
        return;
      }
      $("buildSource").disabled = false;
      if (job.status === "built") {
        var select = $("softwareEntrypoint");
        select.replaceChildren();
        job.executables.forEach(function(path) {
          var option = document.createElement("option");
          option.value = path;
          option.textContent = path;
          select.appendChild(option);
        });
        select.disabled = job.executables.length === 0;
        $("installSource").disabled = job.executables.length === 0;
        $("softwareStatus").textContent = "Build complete. Select the executable to add it to this RAM session.";
      } else {
        $("softwareStatus").textContent = job.error || "Build failed.";
      }
    } catch (error) {
      $("softwareStatus").textContent = error.message;
      $("buildSource").disabled = false;
    }
  }

  $("installSource").addEventListener("click", async function() {
    if (!activeBuildJob) return;
    $("installSource").disabled = true;
    try {
      var result = await softwarePost("/api/software/install", {
        job_id: activeBuildJob,
        entrypoint: $("softwareEntrypoint").value,
        launch_mode: $("softwareLaunchMode").value
      });
      $("softwareStatus").textContent = result.message;
      toast(result.name + " installed for this Live session.");
      await loadInstalledApps();
    } catch (error) {
      $("softwareStatus").textContent = error.message;
      $("installSource").disabled = false;
    }
  });

  refreshHealth();
  refreshSystem();
  setInterval(refreshHealth,5000);
  setInterval(refreshSystem,15000);
}());
