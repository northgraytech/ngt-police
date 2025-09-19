window.addEventListener('message', (event) => {
    const data = event.data
    if (data.action === "open") openUi(data)
    else if (data.action === "close") closeUi()
})

const app = document.getElementById('app')
const title = document.getElementById('title')
const displayNameEl = document.getElementById('displayName')
const dutyToggle = document.getElementById('dutyToggle')
const dutyLabel = document.getElementById('dutyLabel')

function openUi(data) {
    title.innerText = data.config?.title || "NGT Police Menu"
    displayNameEl.innerText = data.displayName || (data.pdata?.charinfo?.firstname
        ? `${data.pdata.charinfo.firstname} ${data.pdata.charinfo.lastname}`
        : "Officer")

    dutyToggle.checked = data.onDuty ?? false
    dutyLabel.innerText = dutyToggle.checked ? "On Duty" : "Off Duty"

    app.classList.remove('hidden')
    setActiveTab('actions')
    fetchSubdivisions()
    fetchMyCerts()
}

function closeUi() {
    app.classList.add('hidden')
}

// Close button
document.getElementById('closeBtn').addEventListener('click', () => {
    sendFetch("close")
})

// Duty toggle
dutyToggle.addEventListener('change', () => {
    const on = dutyToggle.checked
    dutyLabel.innerText = on ? "On Duty" : "Off Duty"
    sendFetch("toggleDuty", { on: on })
})

// Tabs
document.querySelectorAll('.tab').forEach(t => t.addEventListener('click', e => {
    document.querySelectorAll('.tab').forEach(x => x.classList.remove('active'))
    e.target.classList.add('active')
    setActiveTab(e.target.dataset.tab)
}))

function setActiveTab(tab) {
    document.querySelectorAll('.tab-panel').forEach(p => p.classList.add('hidden'))
    const panel = document.querySelector(`[data-panel="${tab}"]`)
    if(panel) panel.classList.remove('hidden')
}

// Boss actions
document.getElementById('hireBtn').addEventListener('click', () => {
    sendFetch("bossAction", {
        action: 'hire',
        payload: {
            targetServerId: document.getElementById('targetId').value,
            grade: document.getElementById('targetGrade').value,
            subdivision: document.getElementById('targetSub').value
        }
    })
})

document.getElementById('fireBtn').addEventListener('click', () => {
    sendFetch("bossAction", {
        action: 'fire',
        payload: { targetServerId: document.getElementById('targetId').value }
    })
})

document.getElementById('addCertBtn').addEventListener('click', () => {
    sendFetch("bossAction", {
        action: 'addCertification',
        payload: {
            targetServerId: document.getElementById('targetId').value,
            certName: document.getElementById('certName').value
        }
    })
})

document.getElementById('createSubBtn').addEventListener('click', () => {
    sendFetch("bossAction", {
        action: 'createSubdivision',
        payload: { name: document.getElementById('newSub').value }
    }).then(() => fetchSubdivisions())
})

// Duty list
document.getElementById('refreshDuty').addEventListener('click', fetchDutyList)
function fetchDutyList() {
    sendFetch("getDutyInfo").then(resp => {
        const list = document.getElementById('dutyList')
        list.innerHTML = ""
        (resp.rows || []).forEach(r => {
            const on = r.on_duty == 1
            const seconds = parseInt(r.seconds_on_duty) || 0
            let extra = on && r.last_toggle ? Math.floor(Date.now()/1000 - r.last_toggle) : 0
            const total = seconds + extra
            const mins = Math.floor(total / 60)
            const hours = Math.floor(mins / 60)
            const minsLeft = mins % 60
            const div = document.createElement('div')
            div.className = 'item'
            div.innerText = `${r.displayname || r.identifier} — ${on ? "On Duty" : "Off Duty"} — ${hours}h ${minsLeft}m`
            list.appendChild(div)
        })
    })
}

// Fetch subdivisions
function fetchSubdivisions() {
    sendFetch("getSubdivisions").then(resp => {
        const list = document.getElementById('subList')
        list.innerHTML = ""
        (resp || []).forEach(s => {
            const div = document.createElement('div')
            div.className = 'item'
            div.innerText = `${s.name} — created at ${new Date(s.created_at * 1000).toLocaleString()}`
            list.appendChild(div)
        })
    })
}

// Fetch certifications
function fetchMyCerts() {
    sendFetch("getMyCerts").then(resp => {
        const node = document.getElementById('myCerts')
        node.innerHTML = ""
        (resp || []).forEach(c => {
            const div = document.createElement('div')
            div.className = 'item'
            div.innerText = `${c.certification} — awarded by ${c.awarded_by} on ${new Date(c.awarded_at*1000).toLocaleString()}`
            node.appendChild(div)
        })
    })
}

// Fetch helper
function sendFetch(endpoint, body) {
    return fetch(`https://${GetParentResourceName()}/${endpoint}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(body || {})
    }).then(r => r.json())
}
