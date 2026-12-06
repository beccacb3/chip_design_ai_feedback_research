`timescale 1ns / 1ps

module tb_vga_controller;

    // DUT signals
    reg        reset_n;
    reg        clk_50;
    reg  [8:0] SW;
    reg  [2:0] pixel;
    reg  [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire       VGA_VS;
    wire       VGA_HS;
    wire [10:0] read_addr;

    // Internal DUT signals (for verification)
    wire        clk_25;
    wire [9:0]  hc;
    wire [9:0]  vc;
    wire        vsenable;
    wire        vidon;
    wire [11:0] vid_data;

    // Instantiate DUT
    vga_controller dut (
        .reset_n   (reset_n),
        .clk_50    (clk_50),
        .pixel     (pixel),
        .read_data (read_data),
        .SW        (SW),
        .VGA_R     (VGA_R),
        .VGA_G     (VGA_G),
        .VGA_B     (VGA_B),
        .LEDR      (LEDR),
        .VGA_VS    (VGA_VS),
        .VGA_HS    (VGA_HS),
        .read_addr (read_addr)
    );

    // Access internal signals via hierarchical paths
    assign clk_25   = dut.clk_25;
    assign hc       = dut.hc;
    assign vc       = dut.vc;
    assign vsenable = dut.vsenable;
    assign vidon    = dut.vidon;
    assign vid_data = dut.vid_data;

    // Clock generation: 50 MHz => period 20 ns
    always #10 clk_50 = ~clk_50;

    // Expected state tracking
    reg [9:0]  exp_hc;
    reg [9:0]  exp_vc;
    reg        exp_vsenable;
    reg        exp_vidon;
    reg [11:0] exp_vid_data;
    reg [10:0] exp_read_addr;
    reg        exp_VGA_HS;
    reg        exp_VGA_VS;
    reg [3:0]  exp_VGA_R;
    reg [3:0]  exp_VGA_G;
    reg [3:0]  exp_VGA_B;
    reg [9:0]  exp_LEDR;

    // Helper function to compute expected values based on specification
    function automatic void compute_expected(input [9:0] hc_val, input [9:0] vc_val);
        reg [10:0] hc_div10;
        reg [10:0] vc_div10;
        reg [10:0] vc_div10_times_48;
        reg [11:0] vid_data_local;
    begin
        // Horizontal sync timing [REQ_HORIZONTAL_SYNC_TIMING]
        // VGA_HS high: visible (0-639), front porch (640-655), back porch (752-799)
        // VGA_HS low: sync pulse (656-751)
        if (hc_val < 656)
            exp_VGA_HS = 1'b1;
        else if (hc_val < 752)
            exp_VGA_HS = 1'b0;
        else
            exp_VGA_HS = 1'b1;

        // Vertical sync timing [REQ_VERTICAL_SYNC_TIMING]
        // VGA_VS high: visible (0-479), front porch (480-490), back porch (493-523)
        // VGA_VS low: sync pulse (491-492)
        if (vc_val < 491)
            exp_VGA_VS = 1'b1;
        else if (vc_val < 493)
            exp_VGA_VS = 1'b0;
        else
            exp_VGA_VS = 1'b1;

        // vsenable: asserted only at hc=799 [REQ_HORIZONTAL_SYNC_TIMING]
        exp_vsenable = (hc_val == 799) ? 1'b1 : 1'b0;

        // vidon: visible region is hc < 640 && vc < 480 [REQ_VISIBLE_REGION_DETECTION]
        exp_vidon = (hc_val < 640 && vc_val < 480) ? 1'b1 : 1'b0;

        // vid_data and read_addr [REQ_READ_ADDR_GENERATION]
        if (hc_val < 400 && vc_val < 480) begin
            // Use temporary variables to avoid part-select on arithmetic
            hc_div10 = hc_val / 10;
            vc_div10 = vc_val / 10;
            vc_div10_times_48 = vc_div10 * 48;
            exp_read_addr = hc_div10 + vc_div10_times_48;
            vid_data_local = 12'd10;
        end else begin
            exp_read_addr = 11'd0;
            vid_data_local = 12'b101010101010;
        end
        exp_vid_data = vid_data_local;

        // RGB outputs [REQ_PIXEL_OUTPUT_VISIBLE] and [REQ_PIXEL_OUTPUT_BLANKING]
        if (exp_vidon) begin
            // Test pattern area: hc < 480 && vc < 400
            if (hc_val < 480 && vc_val < 400) begin
                // vid_data is 12 bits: split into 4-bit R, G, B channels
                exp_VGA_R = vid_data_local[11:8];
                exp_VGA_G = vid_data_local[7:4];
                exp_VGA_B = vid_data_local[3:0];
            end else begin
                // Visible but outside test pattern area: drive black
                exp_VGA_R = 4'd0;
                exp_VGA_G = 4'd0;
                exp_VGA_B = 4'd0;
            end
        end else begin
            // Blanking: drive black
            exp_VGA_R = 4'd0;
            exp_VGA_G = 4'd0;
            exp_VGA_B = 4'd0;
        end

        // LEDR [REQ_LED_STATUS_OUTPUT]
        exp_LEDR = {reset_n, SW};
    end
    endfunction

    // Task to check outputs against expected values
    task automatic check_outputs(input string check_name);
    begin
        if (VGA_HS !== exp_VGA_HS) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] %s: VGA_HS mismatch. Expected %b, got %b (hc=%0d, vc=%0d)",
                   check_name, exp_VGA_HS, VGA_HS, hc, vc);
        end
        if (VGA_VS !== exp_VGA_VS) begin
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] %s: VGA_VS mismatch. Expected %b, got %b (hc=%0d, vc=%0d)",
                   check_name, exp_VGA_VS, VGA_VS, hc, vc);
        end
        if (VGA_R !== exp_VGA_R) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE/BLANKING] %s: VGA_R mismatch. Expected %h, got %h (hc=%0d, vc=%0d, vidon=%b)",
                   check_name, exp_VGA_R, VGA_R, hc, vc, vidon);
        end
        if (VGA_G !== exp_VGA_G) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE/BLANKING] %s: VGA_G mismatch. Expected %h, got %h (hc=%0d, vc=%0d, vidon=%b)",
                   check_name, exp_VGA_G, VGA_G, hc, vc, vidon);
        end
        if (VGA_B !== exp_VGA_B) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE/BLANKING] %s: VGA_B mismatch. Expected %h, got %h (hc=%0d, vc=%0d, vidon=%b)",
                   check_name, exp_VGA_B, VGA_B, hc, vc, vidon);
        end
        if (read_addr !== exp_read_addr) begin
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION] %s: read_addr mismatch. Expected %0d, got %0d (hc=%0d, vc=%0d)",
                   check_name, exp_read_addr, read_addr, hc, vc);
        end
        if (LEDR !== exp_LEDR) begin
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT] %s: LEDR mismatch. Expected %b, got %b",
                   check_name, exp_LEDR, LEDR);
        end
    end
    endtask

    // Task to wait for one clk_50 cycle and check outputs
    // Sample on negedge clk_50 to avoid races with DUT state changes on posedge
    task automatic wait_clk50_and_check(input string check_name);
    begin
        @(negedge clk_50);
        // DUT updates on posedge clk_50 (clk_25 toggles on posedge clk_50).
        // By negedge, all DUT outputs are stable.
        compute_expected(hc, vc);
        check_outputs(check_name);
    end
    endtask

    // Task to check current state without advancing time
    // Assumes we are already at a stable point (e.g., after negedge or after reset)
    task automatic check_current_state(input string check_name);
    begin
        compute_expected(hc, vc);
        check_outputs(check_name);
    end
    endtask

    // Task to apply reset and verify reset conditions
    task automatic apply_reset();
    begin
        reset_n = 1'b0;
        SW = 9'h0;
        pixel = 3'h0;
        read_data = 3'h0;
        @(negedge clk_50);
        // Check reset state [REQ_CLK_DIV_RESET]
        if (clk_25 !== 1'b0) begin
            $fatal(1, "FAIL [REQ_CLK_DIV_RESET] After reset, clk_25 not 0. Got %b", clk_25);
        end
        // Check reset state [REQ_HORIZONTAL_COUNTER_RESET]
        if (hc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_COUNTER_RESET] After reset, hc not 0. Got %0d", hc);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_COUNTER_RESET] After reset, VGA_HS not deasserted (1). Got %b", VGA_HS);
        end
        if (vsenable !== 1'b0) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_COUNTER_RESET] After reset, vsenable not 0. Got %b", vsenable);
        end
        // Check reset state [REQ_VERTICAL_COUNTER_RESET]
        if (vc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_VERTICAL_COUNTER_RESET] After reset, vc not 0. Got %0d", vc);
        end
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL [REQ_VERTICAL_COUNTER_RESET] After reset, VGA_VS not deasserted (1). Got %b", VGA_VS);
        end
        // Release reset
        reset_n = 1'b1;
        @(negedge clk_50);
    end
    endtask

    // Task to advance horizontal counter by N steps, checking at each step
    task automatic advance_hc(input int steps, input string check_prefix);
        int i;
    begin
        for (i = 0; i < steps; i++) begin
            wait_clk50_and_check($sformatf("%s_hc_step_%0d", check_prefix, i));
        end
    end
    endtask

    // Task to advance to a specific hc value
    task automatic advance_to_hc(input [9:0] target_hc, input string check_prefix);
    begin
        while (hc != target_hc) begin
            wait_clk50_and_check($sformatf("%s_advancing_to_hc_%0d", check_prefix, target_hc));
        end
    end
    endtask

    // Task to advance to a specific vc value by completing full lines
    task automatic advance_to_vc(input [9:0] target_vc, input string check_prefix);
    begin
        while (vc != target_vc) begin
            // Advance through one complete line
            while (hc < 799) begin
                wait_clk50_and_check($sformatf("%s_advancing_to_vc_%0d_hc_%0d", check_prefix, target_vc, hc));
            end
            // hc=799, one more cycle to wrap to hc=0 and increment vc
            wait_clk50_and_check($sformatf("%s_wrap_hc_at_vc_%0d", check_prefix, vc));
        end
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk_50 = 1'b0;
        reset_n = 1'b1;
        SW = 9'h0;
        pixel = 3'h0;
        read_data = 3'h0;

        // =============================================
        // Test reset conditions
        // =============================================
        $display("Testing reset conditions...");
        apply_reset();

        // Check state immediately after reset release (hc=0, vc=0)
        // At (0,0): vidon=1, test pattern area, read_addr area active
        // vid_data=12'd10 => RGB = {4'h0, 4'h0, 4'hA}
        check_current_state("after_reset_release");

        // =============================================
        // Test clock division [REQ_CLK_DIV_RESET]
        // =============================================
        $display("Testing clock division...");
        // After reset release, clk_25 should toggle on every clk_50 rising edge.
        // We sample on negedge clk_50 to observe the stable clk_25 value.
        begin
            reg exp_clk_25_toggle;
            integer i;
            exp_clk_25_toggle = 1'b0; // starts at 0 after reset
            for (i = 0; i < 20; i++) begin
                @(negedge clk_50);
                // clk_25 toggles on posedge clk_50, so after negedge it reflects the new value
                exp_clk_25_toggle = ~exp_clk_25_toggle;
                if (clk_25 !== exp_clk_25_toggle) begin
                    $fatal(1, "FAIL [REQ_CLK_DIV_RESET] clk_25 toggle error at cycle %0d. Expected %b, got %b",
                           i, exp_clk_25_toggle, clk_25);
                end
            end
        end

        // =============================================
        // Test horizontal counter and sync timing [REQ_HORIZONTAL_SYNC_TIMING]
        // =============================================
        $display("Testing horizontal timing...");
        apply_reset();
        check_current_state("horiz_test_start");

        // Check visible region: hc 0 to 639
        begin
            integer h;
            for (h = 0; h < 640; h++) begin
                if (h > 0) begin
                    wait_clk50_and_check($sformatf("hc_visible_%0d", h));
                end
                if (VGA_HS !== 1'b1) begin
                    $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS not high in visible region hc=%0d. Got %b", h, VGA_HS);
                end
                if (vsenable !== 1'b0) begin
                    $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] vsenable asserted during visible region hc=%0d. Got %b", h, vsenable);
                end
            end
        end

        // Check front porch: hc 640 to 655
        begin
            integer h;
            for (h = 640; h < 656; h++) begin
                wait_clk50_and_check($sformatf("hc_front_porch_%0d", h));
                if (VGA_HS !== 1'b1) begin
                    $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS not high in front porch hc=%0d. Got %b", h, VGA_HS);
                end
            end
        end

        // Check sync pulse: hc 656 to 751
        begin
            integer h;
            for (h = 656; h < 752; h++) begin
                wait_clk50_and_check($sformatf("hc_sync_pulse_%0d", h));
                if (VGA_HS !== 1'b0) begin
                    $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS not low in sync pulse hc=%0d. Got %b", h, VGA_HS);
                end
            end
        end

        // Check back porch: hc 752 to 799
        begin
            integer h;
            for (h = 752; h < 800; h++) begin
                wait_clk50_and_check($sformatf("hc_back_porch_%0d", h));
                if (VGA_HS !== 1'b1) begin
                    $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS not high in back porch hc=%0d. Got %b", h, VGA_HS);
                end
                // Check vsenable at hc=799
                if (h == 799) begin
                    if (vsenable !== 1'b1) begin
                        $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] vsenable not asserted at hc=799. Got %b", vsenable);
                    end
                end
            end
        end

        // After hc=799, it should wrap to 0 and vc should increment
        wait_clk50_and_check("hc_wrap_to_0");
        if (hc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] hc did not wrap to 0 after 799. Got %0d", hc);
        end
        if (vc !== 10'd1) begin
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] vc did not increment after hc wrap. Expected 1, got %0d", vc);
        end

        // =============================================
        // Test vertical counter and sync timing [REQ_VERTICAL_SYNC_TIMING]
        // =============================================
        $display("Testing vertical timing...");
        apply_reset();
        check_current_state("vert_test_start");

        // Advance through visible region: vc 0 to 479
        // We already checked vc=0, advance to vc=1..479
        begin
            integer v;
            for (v = 1; v < 480; v++) begin
                advance_to_vc(v, $sformatf("vert_visible_vc_%0d", v));
                // Check VGA_VS is high in visible region
                if (VGA_VS !== 1'b1) begin
                    $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] VGA_VS not high in visible region vc=%0d. Got %b", v, VGA_VS);
                end
            end
        end

        // Check front porch: vc 480 to 490
        begin
            integer v;
            for (v = 480; v < 491; v++) begin
                advance_to_vc(v, $sformatf("vert_front_porch_vc_%0d", v));
                if (VGA_VS !== 1'b1) begin
                    $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] VGA_VS not high in front porch vc=%0d. Got %b", v, VGA_VS);
                end
            end
        end

        // Check sync pulse: vc 491 to 492
        begin
            integer v;
            for (v = 491; v < 493; v++) begin
                advance_to_vc(v, $sformatf("vert_sync_pulse_vc_%0d", v));
                if (VGA_VS !== 1'b0) begin
                    $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] VGA_VS not low in sync pulse vc=%0d. Got %b", v, VGA_VS);
                end
            end
        end

        // Check back porch: vc 493 to 523
        begin
            integer v;
            for (v = 493; v < 524; v++) begin
                advance_to_vc(v, $sformatf("vert_back_porch_vc_%0d", v));
                if (VGA_VS !== 1'b1) begin
                    $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] VGA_VS not high in back porch vc=%0d. Got %b", v, VGA_VS);
                end
            end
        end

        // After vc=523, it should wrap to 0
        // We are at vc=523, hc=0. Advance to end of line to trigger wrap.
        advance_to_hc(799, "vc523_to_end");
        wait_clk50_and_check("vc_wrap_to_0");
        if (vc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] vc did not wrap to 0 after 523. Got %0d", vc);
        end

        // =============================================
        // Test pixel output blanking [REQ_PIXEL_OUTPUT_BLANKING]
        // =============================================
        $display("Testing pixel output blanking...");
        apply_reset();
        check_current_state("blanking_test_start");

        // Horizontal blanking: advance to hc=640, vc=0
        advance_to_hc(640, "to_horiz_blanking");
        if (vidon !== 1'b0) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 0 at hc=640. Got %b", vidon);
        end
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_BLANKING] RGB not 0 during horizontal blanking. R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end

        // Vertical blanking: advance to vc=480, hc=0
        apply_reset();
        advance_to_vc(480, "to_vert_blanking");
        if (vidon !== 1'b0) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 0 at vc=480. Got %b", vidon);
        end
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_BLANKING] RGB not 0 during vertical blanking. R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end

        // =============================================
        // Test pixel output visible [REQ_PIXEL_OUTPUT_VISIBLE]
        // =============================================
        $display("Testing pixel output visible...");
        apply_reset();
        check_current_state("visible_test_start");

        // At hc=0, vc=0: vidon=1, test pattern area (hc<480, vc<400)
        // read_addr area active (hc<400, vc<480) => vid_data=12'd10
        // RGB = {vid_data[11:8], vid_data[7:4], vid_data[3:0]} = {4'h0, 4'h0, 4'hA}
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'hA) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE] RGB mismatch at (0,0). Expected R=0 G=0 B=A, got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end

        // Move to hc=400, vc=0: still visible, still test pattern area (hc<480, vc<400)
        // but outside read_addr area (hc>=400) => vid_data=12'b101010101010 = 12'hAAA
        // RGB = {4'hA, 4'hA, 4'hA}
        advance_to_hc(400, "to_hc400");
        if (VGA_R !== 4'hA || VGA_G !== 4'hA || VGA_B !== 4'hA) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE] RGB mismatch at hc=400. Expected R=A G=A B=A, got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end

        // Move to hc=480, vc=0: visible but outside test pattern area (hc>=480)
        // Expect RGB=0
        advance_to_hc(480, "to_hc480");
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE] RGB not 0 outside test pattern area at hc=480. R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end

        // Move to vc=400, hc=0: visible but outside test pattern area (vc>=400)
        apply_reset();
        advance_to_vc(400, "to_vc400");
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE] RGB not 0 outside test pattern area at vc=400. R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end

        // ==============================================
        // Test read address generation [REQ_READ_ADDR_GENERATION]
        // ==============================================
        $display("Testing read address generation...");
        apply_reset();
        check_current_state("read_addr_test_start");

        // hc=0, vc=0 => read_addr = 0/10 + (0/10)*48 = 0
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION] read_addr not 0 at (0,0). Got %0d", read_addr);
        end

        // hc=10, vc=0 => read_addr = 1 + 0 = 1
        advance_to_hc(10, "to_hc10");
        if (read_addr !== 11'd1) begin
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION] read_addr not 1 at (10,0). Got %0d", read_addr);
        end

        // hc=0, vc=10 => read_addr = 0 + 1*48 = 48
        apply_reset();
        advance_to_vc(10, "to_vc10");
        if (read_addr !== 11'd48) begin
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION] read_addr not 48 at (0,10). Got %0d", read_addr);
        end

        // hc=400, vc=0 => outside read_addr area, read_addr=0
        apply_reset();
        advance_to_hc(400, "to_hc400_read_addr");
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION] read_addr not 0 outside read_addr area at hc=400. Got %0d", read_addr);
        end

        // hc=0, vc=480 => outside read_addr area (vc>=480), read_addr=0
        apply_reset();
        advance_to_vc(480, "to_vc480_read_addr");
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION] read_addr not 0 outside read_addr area at vc=480. Got %0d", read_addr);
        end

        // =============================================
        // Test visible region detection [REQ_VISIBLE_REGION_DETECTION]
        // =============================================
        $display("Testing visible region detection...");
        apply_reset();
        check_current_state("vidon_test_start");

        // vidon should be 1 at (0,0)
        if (vidon !== 1'b1) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 1 at (0,0). Got %b", vidon);
        end

        // vidon should be 0 at (640,0)
        advance_to_hc(640, "to_hc640_vidon");
        if (vidon !== 1'b0) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 0 at (640,0). Got %b", vidon);
        end

        // vidon should be 0 at (0,480)
        apply_reset();
        advance_to_vc(480, "to_vc480_vidon");
        if (vidon !== 1'b0) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 0 at (0,480). Got %b", vidon);
        end

        // vidon should be 1 at (639,479) - corner of visible region
        apply_reset();
        advance_to_vc(479, "to_vc479");
        advance_to_hc(639, "to_hc639");
        if (vidon !== 1'b1) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 1 at (639,479). Got %b", vidon);
        end

        // =============================================
        // Test LED status output [REQ_LED_STATUS_OUTPUT]
        // =============================================
        $display("Testing LED status output...");
        apply_reset();
        check_current_state("led_test_start");

        // After reset, reset_n=1, SW=0 => LEDR = {1'b1, 9'h0} = 10'b1000000000
        if (LEDR !== 10'b1000000000) begin
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT] LEDR mismatch after reset. Expected 10'b1000000000, got %b", LEDR);
        end

        // Change SW to 0x155
        SW = 9'h155;
        @(negedge clk_50);
        if (LEDR !== {reset_n, SW}) begin
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT] LEDR mismatch with SW=0x155. Expected %b, got %b",
                   {reset_n, SW}, LEDR);
        end

        // Change SW to 0x0AA
        SW = 9'h0AA;
        @(negedge clk_50);
        if (LEDR !== {reset_n, SW}) begin
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT] LEDR mismatch with SW=0x0AA. Expected %b, got %b",
                   {reset_n, SW}, LEDR);
        end

        // Test LEDR[9] reflects reset_n
        // Assert reset
        reset_n = 1'b0;
        @(negedge clk_50);
        if (LEDR !== {reset_n, SW}) begin
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT] LEDR mismatch with reset_n=0. Expected %b, got %b",
                   {reset_n, SW}, LEDR);
        end

        // Release reset
        reset_n = 1'b1;
        @(negedge clk_50);
        if (LEDR !== {reset_n, SW}) begin
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT] LEDR mismatch after reset release. Expected %b, got %b",
                   {reset_n, SW}, LEDR);
        end

        // =============================================
        // Additional corner case: last back porch count for horizontal
        // =============================================
        $display("Testing horizontal last back porch count...");
        apply_reset();
        advance_to_hc(799, "to_hc799_corner");
        // hc=799 is back porch, VGA_HS should be 1
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS not high at hc=799. Got %b", VGA_HS);
        end
        // Next clock, hc should wrap to 0
        wait_clk50_and_check("hc_wrap_from_799");
        if (hc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] hc not 0 after 799. Got %0d", hc);
        end

        // =============================================
        // Additional corner case: last back porch count for vertical
        // =============================================
        $display("Testing vertical last back porch count...");
        apply_reset();
        advance_to_vc(523, "to_vc523_corner");
        // vc=523 is back porch, VGA_VS should be 1
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] VGA_VS not high at vc=523. Got %b", VGA_VS);
        end
        // Advance to end of line to trigger vc wrap
        advance_to_hc(799, "vc523_to_hc799");
        wait_clk50_and_check("vc_wrap_from_523");
        if (vc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] vc not 0 after 523. Got %0d", vc);
        end

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
