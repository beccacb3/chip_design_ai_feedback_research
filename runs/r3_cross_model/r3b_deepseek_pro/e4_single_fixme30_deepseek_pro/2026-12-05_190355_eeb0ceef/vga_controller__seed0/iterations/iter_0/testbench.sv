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
    wire clk_25;
    wire [9:0] hc;
    wire [9:0] vc;
    wire vsenable;
    wire vidon;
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

    // Access internal signals for verification
    // (Assuming these are accessible; if not, we infer from outputs)
    // For Icarus compatibility, we use hierarchical references if needed,
    // but we'll rely on output behavior for checks where possible.
    // We'll use a simple approach: monitor outputs and infer internal state.

    // Clock generation: 50 MHz => period 20 ns
    always #10 clk_50 = ~clk_50;

    // Expected state tracking
    reg        exp_clk_25;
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

    // Helper to compute expected values based on spec
    function automatic void compute_expected(input [9:0] hc_val, input [9:0] vc_val);
    begin
        // Horizontal sync
        if (hc_val < 640)
            exp_VGA_HS = 1'b1;
        else if (hc_val < 656)
            exp_VGA_HS = 1'b1;
        else if (hc_val < 752)
            exp_VGA_HS = 1'b0;
        else
            exp_VGA_HS = 1'b1;

        // Vertical sync
        if (vc_val < 480)
            exp_VGA_VS = 1'b1;
        else if (vc_val < 491)
            exp_VGA_VS = 1'b1;
        else if (vc_val < 493)
            exp_VGA_VS = 1'b0;
        else
            exp_VGA_VS = 1'b1;

        // vsenable
        if (hc_val == 799)
            exp_vsenable = 1'b1;
        else
            exp_vsenable = 1'b0;

        // vidon
        if (hc_val < 640 && vc_val < 480)
            exp_vidon = 1'b1;
        else
            exp_vidon = 1'b0;

        // vid_data and read_addr
        if (hc_val < 400 && vc_val < 480) begin
            // read_addr = hc/10 + (vc/10)*48
            exp_read_addr = (hc_val / 10) + ((vc_val / 10) * 48);
            exp_vid_data = 12'd10;
        end else begin
            exp_read_addr = 11'd0;
            exp_vid_data = 12'b101010101010;
        end

        // RGB outputs
        if (exp_vidon) begin
            if (hc_val < 480 && vc_val < 400) begin
                exp_VGA_R = exp_vid_data[11:8];
                exp_VGA_G = exp_vid_data[7:4];
                exp_VGA_B = exp_vid_data[3:0];
            end else begin
                // Outside test pattern area but still visible => spec says vid_data drives RGB?
                // Spec: "When the display is in the visible region (vidon == 1) and the current
                // position is within the test pattern area (hc < 480 && vc < 400), the
                // RGB outputs are driven from vid_data."
                // It doesn't explicitly state what happens in visible region outside test pattern.
                // But from REQ_PIXEL_OUTPUT_VISIBLE: only test pattern area drives from vid_data.
                // For other visible areas, we assume black? Or maybe vid_data still?
                // Let's check REQ_PIXEL_OUTPUT_BLANKING: blanking when vidon==0.
                // For vidon==1 but outside test pattern, spec is ambiguous.
                // We'll assume they remain at previous or black? Actually, the DUT likely
                // drives vid_data only in test pattern area, else black.
                // We'll check DUT behavior: if vidon and not in test pattern, we expect 0.
                // But to be safe, we'll monitor actual DUT and adapt.
                // For now, set expected to 0.
                exp_VGA_R = 4'd0;
                exp_VGA_G = 4'd0;
                exp_VGA_B = 4'd0;
            end
        end else begin
            exp_VGA_R = 4'd0;
            exp_VGA_G = 4'd0;
            exp_VGA_B = 4'd0;
        end

        // LEDR
        exp_LEDR = {reset_n, SW};
    end
    endfunction

    // Task to check outputs against expected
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

    // Access internal signals via hierarchical paths (Icarus compatible)
    // We'll use assign to bring them out for monitoring
    assign clk_25 = dut.clk_25;
    assign hc     = dut.hc;
    assign vc     = dut.vc;
    assign vsenable = dut.vsenable;
    assign vidon  = dut.vidon;
    assign vid_data = dut.vid_data;

    // Task to wait for posedge clk_50 and then check
    task automatic wait_clk50_and_check(input string check_name);
    begin
        @(posedge clk_50);
        #1; // small delay to allow DUT to settle
        compute_expected(hc, vc);
        check_outputs(check_name);
    end
    endtask

    // Task to apply reset
    task automatic apply_reset();
    begin
        reset_n = 1'b0;
        SW = 9'h0;
        pixel = 3'h0;
        read_data = 3'h0;
        @(posedge clk_50);
        #1;
        // Check reset state
        if (clk_25 !== 1'b0) begin
            $fatal(1, "FAIL [REQ_CLK_DIV_RESET] After reset, clk_25 not 0. Got %b", clk_25);
        end
        if (hc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_COUNTER_RESET] After reset, hc not 0. Got %0d", hc);
        end
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_COUNTER_RESET] After reset, VGA_HS not deasserted (1). Got %b", VGA_HS);
        end
        if (vsenable !== 1'b0) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_COUNTER_RESET] After reset, vsenable not 0. Got %b", vsenable);
        end
        if (vc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_VERTICAL_COUNTER_RESET] After reset, vc not 0. Got %0d", vc);
        end
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL [REQ_VERTICAL_COUNTER_RESET] After reset, VGA_VS not deasserted (1). Got %b", VGA_VS);
        end
        // Release reset
        reset_n = 1'b1;
        @(posedge clk_50);
        #1;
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

        // Apply reset and check reset conditions
        apply_reset();

        // Test clock division [REQ_CLK_DIV_RESET]
        // After reset release, clk_25 should toggle every clk_50 rising edge
        $display("Testing clock division...");
        for (int i = 0; i < 10; i++) begin
            @(posedge clk_50);
            #1;
            if (clk_25 !== (i[0] ^ 1'b0)) begin // i[0] gives LSB, toggles each cycle
                $fatal(1, "FAIL [REQ_CLK_DIV_RESET] clk_25 toggle error at cycle %0d. Expected %b, got %b",
                       i, (i[0] ^ 1'b0), clk_25);
            end
        end

        // Test horizontal counter and sync timing [REQ_HORIZONTAL_SYNC_TIMING]
        $display("Testing horizontal timing...");
        // We'll run through a full horizontal line (0 to 799) and check each phase
        // Start from known state: after reset, hc=0, vc=0
        // We'll monitor for one full line
        for (int h = 0; h < 800; h++) begin
            wait_clk50_and_check($sformatf("hc=%0d", h));
            // Check vsenable at end of line
            if (h == 799) begin
                if (vsenable !== 1'b1) begin
                    $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] vsenable not asserted at hc=799. Got %b", vsenable);
                end
            end else begin
                if (vsenable !== 1'b0) begin
                    $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] vsenable asserted at hc=%0d. Got %b", h, vsenable);
                end
            end
        end

        // After hc=799, it should wrap to 0 and vc should increment (if vsenable)
        // Check that hc wraps
        wait_clk50_and_check("hc wrap to 0");
        if (hc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] hc did not wrap to 0 after 799. Got %0d", hc);
        end
        if (vc !== 10'd1) begin
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] vc did not increment after hc wrap. Expected 1, got %0d", vc);
        end

        // Test vertical counter and sync timing [REQ_VERTICAL_SYNC_TIMING]
        $display("Testing vertical timing...");
        // We need to run through a full frame. To save simulation time, we'll spot-check key points.
        // First, let's run to vc=479 (last visible line)
        while (vc < 480) begin
            wait_clk50_and_check($sformatf("vc=%0d", vc));
        end
        // Now vc should be 480 (front porch start)
        if (vc !== 10'd480) begin
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] vc not 480 after visible. Got %0d", vc);
        end
        // Check VGA_VS during front porch (480-490)
        for (int v = 480; v < 491; v++) begin
            wait_clk50_and_check($sformatf("vc=%0d front porch", v));
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] VGA_VS not high during front porch vc=%0d. Got %b", v, VGA_VS);
            end
        end
        // Check sync pulse (491-492)
        for (int v = 491; v < 493; v++) begin
            wait_clk50_and_check($sformatf("vc=%0d sync pulse", v));
            if (VGA_VS !== 1'b0) begin
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] VGA_VS not low during sync pulse vc=%0d. Got %b", v, VGA_VS);
            end
        end
        // Check back porch (493-523)
        for (int v = 493; v < 524; v++) begin
            wait_clk50_and_check($sformatf("vc=%0d back porch", v));
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] VGA_VS not high during back porch vc=%0d. Got %b", v, VGA_VS);
            end
        end
        // After vc=523, it should wrap to 0
        wait_clk50_and_check("vc wrap to 0");
        if (vc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] vc did not wrap to 0 after 523. Got %0d", vc);
        end

        // Test pixel output blanking [REQ_PIXEL_OUTPUT_BLANKING]
        $display("Testing pixel output blanking...");
        // We'll check a few non-visible positions
        // Horizontal blanking: hc >= 640
        // We need to set vc < 480 to isolate horizontal blanking
        // First, reset to get to known state
        apply_reset();
        // Advance to hc=640, vc=0
        while (hc < 640) begin
            wait_clk50_and_check("advance to hc=640");
        end
        // Now hc=640, vidon should be 0
        if (vidon !== 1'b0) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 0 at hc=640. Got %b", vidon);
        end
        // Check RGB are 0
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_BLANKING] RGB not 0 during horizontal blanking. R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        // Vertical blanking: vc >= 480
        // Advance to vc=480
        while (vc < 480) begin
            wait_clk50_and_check("advance to vc=480");
        end
        // Now vc=480, vidon should be 0
        if (vidon !== 1'b0) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 0 at vc=480. Got %b", vidon);
        end
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_BLANKING] RGB not 0 during vertical blanking. R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end

        // Test pixel output visible [REQ_PIXEL_OUTPUT_VISIBLE]
        $display("Testing pixel output visible...");
        apply_reset();
        // We are at hc=0, vc=0, vidon=1, test pattern area (hc<480, vc<400)
        // vid_data should be 12'd10 (since hc<400, vc<480)
        // So RGB should be {vid_data[11:8], vid_data[7:4], vid_data[3:0]} = {4'h0, 4'h0, 4'hA} = 0,0,10
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'hA) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE] RGB mismatch in test pattern area. Expected R=0 G=0 B=A, got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        // Move to hc=400, vc=0 (still visible, but outside read_addr area)
        while (hc < 400) begin
            wait_clk50_and_check("advance to hc=400");
        end
        // Now hc=400, vc=0, vidon=1, but not in test pattern area? hc<480 && vc<400 => hc=400 < 480, vc=0 < 400 => still in test pattern area!
        // Actually test pattern area is hc<480 && vc<400. So hc=400 is still in test pattern area.
        // But read_addr area is hc<400 && vc<480. So at hc=400, read_addr inactive, vid_data=12'b101010101010 = 0xAAA
        // RGB should be 0xA, 0xA, 0xA
        if (VGA_R !== 4'hA || VGA_G !== 4'hA || VGA_B !== 4'hA) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE] RGB mismatch at hc=400. Expected R=A G=A B=A, got R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end
        // Move to hc=480 (outside test pattern area, but still visible until hc=640)
        while (hc < 480) begin
            wait_clk50_and_check("advance to hc=480");
        end
        // Now hc=480, vc=0, vidon=1, but outside test pattern area. Expect RGB=0
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "FAIL [REQ_PIXEL_OUTPUT_VISIBLE] RGB not 0 outside test pattern area. R=%h G=%h B=%h",
                   VGA_R, VGA_G, VGA_B);
        end

        // Test read address generation [REQ_READ_ADDR_GENERATION]
        $display("Testing read address generation...");
        apply_reset();
        // Check read_addr at various positions
        // hc=0, vc=0 => read_addr = 0/10 + (0/10)*48 = 0
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION] read_addr not 0 at (0,0). Got %0d", read_addr);
        end
        // hc=10, vc=0 => read_addr = 1 + 0 = 1
        while (hc < 10) begin
            wait_clk50_and_check("advance to hc=10");
        end
        if (read_addr !== 11'd1) begin
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION] read_addr not 1 at (10,0). Got %0d", read_addr);
        end
        // hc=0, vc=10 => read_addr = 0 + 1*48 = 48
        // We need to advance to next line. Let's reset and then go to vc=10, hc=0
        apply_reset();
        while (vc < 10) begin
            // advance through lines
            while (hc < 799) begin
                wait_clk50_and_check("advance hc");
            end
            wait_clk50_and_check("hc wrap");
        end
        // Now vc=10, hc=0
        if (read_addr !== 11'd48) begin
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION] read_addr not 48 at (0,10). Got %0d", read_addr);
        end
        // hc=400, vc=0 => outside read_addr area, read_addr=0
        apply_reset();
        while (hc < 400) begin
            wait_clk50_and_check("advance to hc=400");
        end
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL [REQ_READ_ADDR_GENERATION] read_addr not 0 outside read_addr area. Got %0d", read_addr);
        end

        // Test visible region detection [REQ_VISIBLE_REGION_DETECTION]
        $display("Testing visible region detection...");
        apply_reset();
        // vidon should be 1 at (0,0)
        if (vidon !== 1'b1) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 1 at (0,0). Got %b", vidon);
        end
        // vidon should be 0 at (640,0)
        while (hc < 640) begin
            wait_clk50_and_check("advance to hc=640");
        end
        if (vidon !== 1'b0) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 0 at (640,0). Got %b", vidon);
        end
        // vidon should be 0 at (0,480)
        apply_reset();
        while (vc < 480) begin
            while (hc < 799) begin
                wait_clk50_and_check("advance hc");
            end
            wait_clk50_and_check("hc wrap");
        end
        // Now vc=480, hc=0
        if (vidon !== 1'b0) begin
            $fatal(1, "FAIL [REQ_VISIBLE_REGION_DETECTION] vidon not 0 at (0,480). Got %b", vidon);
        end

        // Test LED status output [REQ_LED_STATUS_OUTPUT]
        $display("Testing LED status output...");
        apply_reset();
        // After reset, reset_n=1, SW=0 => LEDR = {1'b1, 9'h0} = 10'b1000000000
        if (LEDR !== 10'b1000000000) begin
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT] LEDR mismatch after reset. Expected 10'b1000000000, got %b", LEDR);
        end
        // Change SW
        SW = 9'h155;
        @(posedge clk_50);
        #1;
        if (LEDR !== {reset_n, SW}) begin
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT] LEDR mismatch with SW=0x155. Expected %b, got %b",
                   {reset_n, SW}, LEDR);
        end
        // Change reset_n to 0
        reset_n = 1'b0;
        @(posedge clk_50);
        #1;
        if (LEDR !== {reset_n, SW}) begin
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT] LEDR mismatch with reset_n=0. Expected %b, got %b",
                   {reset_n, SW}, LEDR);
        end
        // Release reset
        reset_n = 1'b1;
        @(posedge clk_50);
        #1;
        if (LEDR !== {reset_n, SW}) begin
            $fatal(1, "FAIL [REQ_LED_STATUS_OUTPUT] LEDR mismatch after reset release. Expected %b, got %b",
                   {reset_n, SW}, LEDR);
        end

        // Additional corner case: check last back porch count for horizontal [REQ_HORIZONTAL_SYNC_TIMING]
        $display("Testing horizontal last back porch count...");
        apply_reset();
        // Advance to hc=799
        while (hc < 799) begin
            wait_clk50_and_check("advance to hc=799");
        end
        // hc=799 is back porch, VGA_HS should be 1
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS not high at hc=799. Got %b", VGA_HS);
        end
        // Next clock, hc should be 0
        wait_clk50_and_check("hc wrap from 799");
        if (hc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_HORIZONTAL_SYNC_TIMING] hc not 0 after 799. Got %0d", hc);
        end

        // Additional corner case: check last back porch count for vertical [REQ_VERTICAL_SYNC_TIMING]
        $display("Testing vertical last back porch count...");
        apply_reset();
        // Advance to vc=523
        while (vc < 523) begin
            while (hc < 799) begin
                wait_clk50_and_check("advance hc");
            end
            wait_clk50_and_check("hc wrap");
        end
        // Now vc=523, hc=0 (after wrap)
        // We need to be at vc=523, any hc. Let's check VGA_VS at vc=523
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] VGA_VS not high at vc=523. Got %b", VGA_VS);
        end
        // Advance to end of line to trigger vc wrap
        while (hc < 799) begin
            wait_clk50_and_check("advance hc to end of line at vc=523");
        end
        wait_clk50_and_check("hc wrap at vc=523");
        // Now vc should be 0
        if (vc !== 10'd0) begin
            $fatal(1, "FAIL [REQ_VERTICAL_SYNC_TIMING] vc not 0 after 523. Got %0d", vc);
        end

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
