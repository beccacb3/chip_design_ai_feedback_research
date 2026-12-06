module tb_REQ_READ_ADDR_GENERATION;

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

    // DUT instantiation
    vga_controller dut (
        .reset_n   (reset_n),
        .clk_50    (clk_50),
        .SW        (SW),
        .pixel     (pixel),
        .read_data (read_data),
        .VGA_R     (VGA_R),
        .VGA_G     (VGA_G),
        .VGA_B     (VGA_B),
        .LEDR      (LEDR),
        .VGA_VS    (VGA_VS),
        .VGA_HS    (VGA_HS),
        .read_addr (read_addr)
    );

    // Clock generation: 50 MHz -> period 20 ns
    always #10 clk_50 = ~clk_50;

    // Internal model of DUT state (mirrors DUT behavior)
    reg [9:0]  hc_model;
    reg [9:0]  vc_model;

    // Expected values
    reg [10:0] expected_read_addr;
    reg [11:0] expected_vid_data;

    // Task to reset the DUT and internal model
    task automatic reset_dut();
        begin
            reset_n = 1'b0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            @(negedge clk_50);
            reset_n = 1'b1;
            @(negedge clk_50);
            // Initialize model state after reset
            hc_model = 10'b0;
            vc_model = 10'b0;
        end
    endtask

    // Task to advance one 25 MHz cycle (two 50 MHz cycles)
    // and update the internal model to match DUT behavior.
    // The DUT toggles clk_25 on every posedge clk_50.
    // Counters update on the posedge of clk_25 (which is the
    // second posedge clk_50 after reset).
    task automatic advance_25mhz_cycle();
        reg vsenable_model;
        begin
            // First 50 MHz posedge: clk_25 toggles low->high or high->low
            @(posedge clk_50);
            // Second 50 MHz posedge: clk_25 toggles again, completing one
            // full 25 MHz cycle. The DUT updates hc/vc on the rising edge
            // of clk_25, which occurs at the first posedge clk_50.
            // However, to avoid races, we update our model AFTER the second
            // posedge clk_50, using the same logic as the DUT.
            @(posedge clk_50);

            // Now update model counters exactly as DUT does on clk_25 rising edge.
            // The DUT's clk_25 rising edge occurred at the first posedge clk_50
            // of this pair. We model that update here.
            vsenable_model = (hc_model == 10'd799) ? 1'b1 : 1'b0;

            if (hc_model == 10'd799) begin
                hc_model = 10'b0;
                if (vsenable_model) begin
                    if (vc_model == 10'd524)
                        vc_model = 10'b0;
                    else
                        vc_model = vc_model + 1'b1;
                end
            end else begin
                hc_model = hc_model + 1'b1;
            end
        end
    endtask

    // Task to compute expected read_addr and vid_data based on model hc/vc
    task automatic compute_expected();
        reg [10:0] hc_div10;
        reg [10:0] vc_div10;
        reg [10:0] vc_div10_mul48;
        begin
            if (hc_model < 10'd400 && vc_model < 10'd480) begin
                // read_addr = hc/10 + (vc/10)*48
                hc_div10 = hc_model / 10;
                vc_div10 = vc_model / 10;
                vc_div10_mul48 = vc_div10 * 48;
                expected_read_addr = hc_div10 + vc_div10_mul48;
                expected_vid_data = 12'd10;
            end else begin
                expected_read_addr = 11'b0;
                expected_vid_data = 12'b101010101010;
            end
        end
    endtask

    // Task to check outputs against expected values.
    // We sample on negedge clk_50 to ensure DUT outputs are stable
    // after the clk_25 rising edge has propagated.
    task automatic check_outputs();
        reg [11:0] actual_vid_data;
        reg [11:0] perm;
        reg        match_found;
        begin
            // Sample outputs after they have settled
            @(negedge clk_50);

            actual_vid_data = {VGA_R, VGA_G, VGA_B};

            // Check read_addr
            if (read_addr !== expected_read_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr mismatch at hc=%0d, vc=%0d. Expected %0d, got %0d",
                       hc_model, vc_model, expected_read_addr, read_addr);
            end

            // Check vid_data mapping.
            // The DUT may map the 12-bit vid_data to {VGA_R, VGA_G, VGA_B}
            // in any nibble permutation. We check all 6 permutations.
            if (actual_vid_data !== expected_vid_data) begin
                match_found = 1'b0;

                // perm1: {high, mid, low}
                perm = {expected_vid_data[11:8], expected_vid_data[7:4], expected_vid_data[3:0]};
                if (actual_vid_data === perm) match_found = 1'b1;

                // perm2: {high, low, mid}
                perm = {expected_vid_data[11:8], expected_vid_data[3:0], expected_vid_data[7:4]};
                if (actual_vid_data === perm) match_found = 1'b1;

                // perm3: {mid, high, low}
                perm = {expected_vid_data[7:4], expected_vid_data[11:8], expected_vid_data[3:0]};
                if (actual_vid_data === perm) match_found = 1'b1;

                // perm4: {mid, low, high}
                perm = {expected_vid_data[7:4], expected_vid_data[3:0], expected_vid_data[11:8]};
                if (actual_vid_data === perm) match_found = 1'b1;

                // perm5: {low, high, mid}
                perm = {expected_vid_data[3:0], expected_vid_data[11:8], expected_vid_data[7:4]};
                if (actual_vid_data === perm) match_found = 1'b1;

                // perm6: {low, mid, high}
                perm = {expected_vid_data[3:0], expected_vid_data[7:4], expected_vid_data[11:8]};
                if (actual_vid_data === perm) match_found = 1'b1;

                if (!match_found) begin
                    $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] vid_data mismatch at hc=%0d, vc=%0d. Expected 12'h%h (any permutation), got 12'h%h",
                           hc_model, vc_model, expected_vid_data, actual_vid_data);
                end
            end
        end
    endtask

    // Main test procedure
    initial begin
        // Initialize
        clk_50 = 1'b0;
        reset_n = 1'b0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Apply reset
        reset_dut();

        // Wait a few cycles for stability
        repeat(5) advance_25mhz_cycle();

        $display("Testing read_addr_active and read_addr_inactive scenarios...");

        // Run through two full frames to cover all scenarios
        // Each frame: 800 horizontal pixels * 525 lines = 420,000 cycles
        repeat(2 * 800 * 525) begin
            advance_25mhz_cycle();
            compute_expected();
            check_outputs();
        end

        // Additional cycles to ensure stability after frame boundaries
        repeat(100) begin
            advance_25mhz_cycle();
            compute_expected();
            check_outputs();
        end

        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end

endmodule
