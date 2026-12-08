import javafx.application.Application;
import javafx.concurrent.Task;
import javafx.geometry.Insets;
import javafx.scene.Scene;
import javafx.scene.control.Alert;
import javafx.scene.control.Button;
import javafx.scene.control.ButtonType;
import javafx.scene.control.Label;
import javafx.scene.control.Tab;
import javafx.scene.control.TabPane;
import javafx.scene.control.TextArea;
import javafx.scene.layout.BorderPane;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.VBox;
import javafx.stage.Screen;
import javafx.stage.Stage;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDateTime;

/** ShakhzodOS Phase 1 welcome app: proves JavaFX works and shows a live system report. */
public class WelcomeApp extends Application {
    private TextArea sysArea;
    private TextArea hwArea;
    private TextArea netArea;
    private Label status;
    private volatile String screenInfo = "unknown";

    public static void main(String[] args) {
        launch(args);
    }

    @Override
    public void start(Stage stage) {
        Screen screen = Screen.getPrimary();
        screenInfo = (int) screen.getBounds().getWidth() + "x" + (int) screen.getBounds().getHeight()
                + " @ " + (int) screen.getDpi() + " dpi";

        Label title = new Label("ShakhzodOS");
        title.setStyle("-fx-font-size: 28px; -fx-font-weight: bold; -fx-text-fill: #7cc4ff;");
        Label sub = new Label("Phase 1 base system - live session");
        sub.setStyle("-fx-text-fill: #9fb0c8;");
        VBox header = new VBox(2, title, sub);
        header.setPadding(new Insets(16, 20, 8, 20));

        sysArea = area();
        hwArea = area();
        netArea = area();
        TabPane tabs = new TabPane(tab("System", sysArea), tab("Hardware", hwArea), tab("Network & Audio", netArea));
        tabs.setTabClosingPolicy(TabPane.TabClosingPolicy.UNAVAILABLE);

        Button refresh = new Button("Refresh");
        refresh.setOnAction(e -> refresh());
        Button save = new Button("Save report");
        save.setOnAction(e -> saveReport());
        Button term = new Button("Terminal");
        term.setOnAction(e -> spawn("xterm"));
        Button install = new Button("Install ShakhzodOS");
        install.setOnAction(e -> spawn("sudo", "calamares"));
        boolean hasInstaller = Files.isExecutable(Path.of("/usr/bin/calamares"));
        install.setVisible(hasInstaller);
        install.setManaged(hasInstaller);
        Button reboot = new Button("Reboot");
        reboot.setOnAction(e -> confirm("Reboot now?", "sudo", "systemctl", "reboot"));
        Button off = new Button("Power off");
        off.setOnAction(e -> confirm("Power off now?", "sudo", "systemctl", "poweroff"));

        status = new Label("Loading...");
        status.setStyle("-fx-text-fill: #9fb0c8;");
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox bar = new HBox(8, refresh, save, term, install, status, spacer, reboot, off);
        bar.setPadding(new Insets(10, 20, 14, 20));
        bar.setAlignment(javafx.geometry.Pos.CENTER_LEFT);

        BorderPane root = new BorderPane();
        root.setStyle("-fx-background-color: #0f1420;");
        root.setTop(header);
        root.setCenter(tabs);
        root.setBottom(bar);

        stage.setTitle("ShakhzodOS Welcome");
        stage.setScene(new Scene(root, 960, 620));
        stage.show();
        refresh();
    }

    private static TextArea area() {
        TextArea a = new TextArea();
        a.setEditable(false);
        a.setWrapText(false);
        a.setStyle("-fx-control-inner-background: #0f1420; -fx-text-fill: #e6edf7;"
                + " -fx-font-family: monospace; -fx-font-size: 13px;");
        return a;
    }

    private static Tab tab(String name, TextArea content) {
        return new Tab(name, content);
    }

    private void refresh() {
        status.setText("Refreshing...");
        Task<String[]> task = new Task<>() {
            @Override
            protected String[] call() {
                return new String[] {systemReport(), hardwareReport(), networkReport()};
            }
        };
        task.setOnSucceeded(e -> {
            String[] r = task.getValue();
            sysArea.setText(r[0]);
            hwArea.setText(r[1]);
            netArea.setText(r[2]);
            status.setText("Updated " + LocalDateTime.now().withNano(0));
        });
        task.setOnFailed(e -> status.setText("Refresh failed: " + task.getException()));
        Thread t = new Thread(task, "refresh");
        t.setDaemon(true);
        t.start();
    }

    private String systemReport() {
        StringBuilder sb = new StringBuilder();
        sb.append(file("/etc/shakhzodos-release", "(no /etc/shakhzodos-release)")).append("\n\n");
        kv(sb, "Boot mode", Files.exists(Path.of("/sys/firmware/efi")) ? "UEFI" : "BIOS (legacy)");
        kv(sb, "Kernel", run("uname -r"));
        kv(sb, "CPU", run("grep -m1 'model name' /proc/cpuinfo | cut -d: -f2") + " x" + run("nproc"));
        kv(sb, "Memory", run("awk '/MemTotal/ {printf \"%.0f MiB\", $2/1024}' /proc/meminfo"));
        kv(sb, "Uptime", run("uptime -p"));
        kv(sb, "User", System.getProperty("user.name"));
        kv(sb, "Screen", screenInfo);
        kv(sb, "Java", System.getProperty("java.runtime.version"));
        kv(sb, "JavaFX", System.getProperty("javafx.runtime.version"));
        kv(sb, "Bootcheck", file("/run/shakhzodos-bootcheck", "(not run yet)"));
        return sb.toString();
    }

    private String hardwareReport() {
        StringBuilder sb = new StringBuilder();
        sb.append("== Block devices ==\n").append(run("lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT")).append("\n\n");
        sb.append("== PCI ==\n").append(run("lspci -nn")).append("\n\n");
        sb.append("== USB ==\n").append(run("lsusb")).append("\n\n");
        sb.append("== Battery ==\n")
          .append(run("for b in /sys/class/power_supply/BAT*; do [ -e \"$b\" ] && echo \"$(basename $b): $(cat $b/capacity)% $(cat $b/status)\"; done; true"));
        return sb.toString();
    }

    private String networkReport() {
        StringBuilder sb = new StringBuilder();
        sb.append("== NetworkManager ==\n").append(run("nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device")).append("\n\n");
        sb.append("== Addresses ==\n").append(run("ip -brief addr")).append("\n\n");
        sb.append("== Radios ==\n").append(run("rfkill list")).append("\n\n");
        sb.append("== Bluetooth ==\n").append(run("systemctl is-active bluetooth")).append("\n\n");
        sb.append("== Audio (PipeWire) ==\n").append(run("wpctl status | head -n 25"));
        return sb.toString();
    }

    private void saveReport() {
        try {
            Path p = Path.of(System.getProperty("user.home"), "shakhzodos-report.txt");
            Files.writeString(p, sysArea.getText() + "\n\n" + hwArea.getText() + "\n\n" + netArea.getText() + "\n",
                    StandardCharsets.UTF_8);
            status.setText("Saved " + p);
        } catch (Exception ex) {
            status.setText("Save failed: " + ex.getMessage());
        }
    }

    private void confirm(String message, String... cmd) {
        Alert a = new Alert(Alert.AlertType.CONFIRMATION, message, ButtonType.YES, ButtonType.NO);
        a.showAndWait().filter(r -> r == ButtonType.YES).ifPresent(r -> spawn(cmd));
    }

    private void spawn(String... cmd) {
        try {
            new ProcessBuilder(cmd).inheritIO().start();
        } catch (Exception ex) {
            status.setText("Cannot run " + cmd[0] + ": " + ex.getMessage());
        }
    }

    private static void kv(StringBuilder sb, String k, String v) {
        sb.append(String.format("%-11s: %s%n", k, v == null ? "?" : v.trim()));
    }

    private static String file(String path, String fallback) {
        try {
            return Files.readString(Path.of(path)).trim();
        } catch (Exception e) {
            return fallback;
        }
    }

    private static String run(String cmd) {
        try {
            Process p = new ProcessBuilder("timeout", "6", "/bin/sh", "-c", cmd).redirectErrorStream(true).start();
            String out = new String(p.getInputStream().readAllBytes(), StandardCharsets.UTF_8).trim();
            p.waitFor();
            return out.isEmpty() ? "(no output)" : out;
        } catch (Exception e) {
            return "(unavailable: " + e.getMessage() + ")";
        }
    }
}
