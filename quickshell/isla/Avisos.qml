pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Las notificaciones las pinta Hokum, que no deja pedirle una lista. Aqui solo se escuchan las que
// pasan por D-Bus y se guardan en memoria (nunca en disco): las de antes de arrancar no salen.
Singleton {
    id: s
    property var lista: []        // la mas nueva primero
    property int ultimo: 0

    function quitar(id) { lista = lista.filter(a => a.id !== id); }
    function leer(linea) {
        let d;
        try { d = JSON.parse(linea).payload.data; } catch (e) { return; }
        const [app, , icono, titulo, cuerpo, , pistas] = d;
        if (pistas?.transient?.data) return;
        const limpio = t => String(t ?? "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim();
        const a = { id: ++ultimo, app: app, icono: icono, entrada: pistas?.["desktop-entry"]?.data ?? "",
                    titulo: limpio(titulo), cuerpo: limpio(cuerpo), hora: Qt.formatTime(new Date(), "HH:mm") };
        lista = [a].concat(lista.filter(x => x.app !== a.app || x.titulo !== a.titulo)).slice(0, 12);
    }

    Process {
        running: true
        // pdeathsig: si se mata el shell, este se va con el (si no, queda huerfano).
        command: ["setpriv", "--pdeathsig", "TERM", "busctl", "--user", "monitor", "--json=short",
                  "--match", "type='method_call',interface='org.freedesktop.Notifications',member='Notify'"]
        stdout: SplitParser { onRead: l => s.leer(l) }
    }
}
