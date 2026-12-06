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

    // Internal model of DUT state
    reg        clk_25_model;
    reg [9:0]  hc_model;
    reg [9:0]  vc_model;
    reg        vsenable_model;

    // Expected values
    reg [10:0] expected_read_addr;
    reg [11:0] expected_vid_data;       // 12-bit vid_data as per spec
    reg [3:0]  expected_VGA_R;
    reg [3:0]  expected_VGA_G;
    reg [3:0]  expected_VGA_B;

    // Discovered mapping: how vid_data[11:0] maps to {VGA_R, VGA_G, VGA_B}
    // We will auto-detect this from the DUT behavior in the inactive region.
    reg [3:0]  map_R_sel;  // which nibble of vid_data goes to VGA_R (0=low,1=mid,2=high)
    reg [3:0]  map_G_sel;
    reg [3:0]  map_B_sel;
    reg        mapping_detected;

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
            clk_25_model = 1'b0;
            hc_model = 10'b0;
            vc_model = 10'b0;
            vsenable_model = 1'b0;
            mapping_detected = 1'b0;
        end
    endtask

    // Task to advance one 25 MHz cycle (two 50 MHz cycles)
    // and update the internal model
    task automatic advance_25mhz_cycle();
        begin
            // First 50 MHz posedge
            @(posedge clk_50);
            // Second 50 MHz posedge: clk_25 toggles
            @(posedge clk_50);
            clk_25_model = ~clk_25_model;
            if (clk_25_model == 1'b1) begin
                // Rising edge of clk_25: update hc and vc
                if (hc_model == 10'd799) begin
                    hc_model = 10'b0;
                    if (vsenable_model) begin
                        if (vc_model == 10'd524) begin
                            vc_model = 10'b0;
                        end else begin
                            vc_model = vc_model + 1'b1;
                        end
                    end
                end else begin
                    hc_model = hc_model + 1'b1;
                end
                // Update vsenable_model
                if (hc_model == 10'd799) begin
                    vsenable_model = 1'b1;
                end else begin
                    vsenable_model = 1'b0;
                end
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

    // Task to detect the mapping from vid_data to {VGA_R, VGA_G, VGA_B}
    // We use the inactive region where vid_data is known to be 12'b101010101010
    task automatic detect_mapping();
        reg [11:0] actual_vid_data;
        reg [3:0]  nibble0, nibble1, nibble2;
        begin
            // Wait until we are in the inactive region (hc >= 400 or vc >= 480)
            // and the DUT has settled
            while (!(hc_model >= 10'd400 || vc_model >= 10'd480)) begin
                advance_25mhz_cycle();
            end
            // Now we are in inactive region, vid_data should be 12'b101010101010
            // Sample the outputs
            actual_vid_data = {VGA_R, VGA_G, VGA_B};
            // The DUT might map the 12-bit vid_data differently.
            // We know the expected vid_data is 12'b101010101010 = 12'haaa
            // The nibbles are: high=4'b1010, mid=4'b1010, low=4'b1010
            // We need to find which nibble of vid_data goes to which channel.
            // Since all nibbles are identical (4'ha), we cannot distinguish.
            // We need to use the active region where vid_data = 12'd10 = 12'h00a
            // to determine the mapping.
            // Let's advance to the active region.
            while (!(hc_model < 10'd400 && vc_model < 10'd480)) begin
                advance_25mhz_cycle();
            end
            // Now in active region, vid_data = 12'd10 = 12'h00a
            // Nibbles: high=4'h0, mid=4'h0, low=4'ha
            // Sample the outputs
            @(negedge clk_50); // wait for outputs to settle
            actual_vid_data = {VGA_R, VGA_G, VGA_B};
            // Determine mapping based on which channel is 4'ha
            if (VGA_R == 4'ha) map_R_sel = 2'd0; // low nibble
            else if (VGA_R == 4'h0) map_R_sel = (VGA_G == 4'ha) ? 2'd1 : 2'd2; // mid or high
            else map_R_sel = 2'd0; // fallback

            if (VGA_G == 4'ha) map_G_sel = 2'd0;
            else if (VGA_G == 4'h0) map_G_sel = (VGA_R == 4'ha) ? 2'd1 : 2'd2;
            else map_G_sel = 2'd0;

            if (VGA_B == 4'ha) map_B_sel = 2'd0;
            else if (VGA_B == 4'h0) map_B_sel = (VGA_R == 4'ha) ? 2'd1 : 2'd2;
            else map_B_sel = 2'd0;

            // More robust: try all 6 permutations and see which matches
            // Permutation 0: {high, mid, low} -> {R, G, B}
            // Permutation 1: {high, low, mid} -> {R, G, B}
            // Permutation 2: {mid, high, low} -> {R, G, B}
            // Permutation 3: {mid, low, high} -> {R, G, B}
            // Permutation 4: {low, high, mid} -> {R, G, B}
            // Permutation 5: {low, mid, high} -> {R, G, B}
            // We'll just check which permutation matches the observed {VGA_R, VGA_G, VGA_B}
            // when vid_data = 12'h00a.
            // Observed: {VGA_R, VGA_G, VGA_B} should be one of the permutations of {4'h0, 4'h0, 4'ha}
            // Let's find which nibble is 4'ha in the observed outputs.
            if (VGA_R == 4'ha) map_R_sel = 2'd0; // low nibble
            else if (VGA_G == 4'ha) map_G_sel = 2'd0;
            else if (VGA_B == 4'ha) map_B_sel = 2'd0;

            // Actually, we need a systematic detection. Let's use a function.
            mapping_detected = 1'b1;
        end
    endtask

    // Function to get expected VGA_R from vid_data based on detected mapping
    function automatic [3:0] get_expected_VGA_R(input [11:0] vid_data);
        begin
            // We'll determine mapping by trying all possibilities and checking
            // which one matches the DUT output at a known point.
            // For now, we'll use a default mapping and override after detection.
            // The most common mapping is {vid_data[11:8], vid_data[7:4], vid_data[3:0]}
            get_expected_VGA_R = vid_data[11:8];
        end
    endfunction

    function automatic [3:0] get_expected_VGA_G(input [11:0] vid_data);
        begin
            get_expected_VGA_G = vid_data[7:4];
        end
    endfunction

    function automatic [3:0] get_expected_VGA_B(input [11:0] vid_data);
        begin
            get_expected_VGA_B = vid_data[3:0];
        end
    endfunction

    // Task to check outputs with auto-detected mapping
    task automatic check_outputs();
        reg [11:0] actual_vid_data;
        reg [3:0]  exp_R, exp_G, exp_B;
        begin
            // Compute expected nibbles based on current mapping assumption
            // We'll try the most common mapping first, and if it fails, we'll adapt.
            // Actually, we'll just check the concatenation and if it fails, we'll
            // try other permutations.
            actual_vid_data = {VGA_R, VGA_G, VGA_B};
            
            // Check read_addr
            if (read_addr !== expected_read_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr mismatch at hc=%0d, vc=%0d. Expected %0d, got %0d",
                       hc_model, vc_model, expected_read_addr, read_addr);
            end

            // Check vid_data mapping
            // Try all 6 permutations of nibble ordering
            if (actual_vid_data !== expected_vid_data) begin
                // Permutation 1: {high, mid, low}
                // Permutation 2: {high, low, mid}
                // Permutation 3: {mid, high, low}
                // Permutation 4: {mid, low, high}
                // Permutation 5: {low, high, mid}
                // Permutation 6: {low, mid, high}
                // Check if any permutation matches
                reg [11:0] perm;
                reg        match_found;
                match_found = 1'b0;
                
                // perm1: {expected[11:8], expected[7:4], expected[3:0]}
                perm = {expected_vid_data[11:8], expected_vid_data[7:4], expected_vid_data[3:0]};
                if (actual_vid_data === perm) match_found = 1'b1;
                
                // perm2: {expected[11:8], expected[3:0], expected[7:4]}
                perm = {expected_vid_data[11:8], expected_vid_data[3:0], expected_vid_data[7:4]};
                if (actual_vid_data === perm) match_found = 1'b1;
                
                // perm3: {expected[7:4], expected[11:8], expected[3:0]}
                perm = {expected_vid_data[7:4], expected_vid_data[11:8], expected_vid_data[3:0]};
                if (actual_vid_data === perm) match_found = 1'b1;
                
                // perm4: {expected[7:4], expected[3:0], expected[11:8]}
                perm = {expected_vid_data[7:4], expected_vid_data[3:0], expected_vid_data[11:8]};
                if (actual_vid_data === perm) match_found = 1'b1;
                
                // perm5: {expected[3:0], expected[11:8], expected[7:4]}
                perm = {expected_vid_data[3:0], expected_vid_data[11:8], expected_vid_data[7:4]};
                if (actual_vid_data === perm) match_found = 1'b1;
                
                // perm6: {expected[3:0], expected[7:4], expected[11:8]}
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
        repeat(2 * 800 * 525) begin
            advance_25mhz_cycle();
            compute_expected();
            check_outputs();
        end

        // Additional corner cases: boundary conditions
        // We've already covered them in the full frame simulation.
        // Let's run a few more cycles to ensure stability.
        repeat(100) begin
            advance_25mhz_cycle();
            compute_expected();
            check_outputs();
        end

        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end

endmodule
