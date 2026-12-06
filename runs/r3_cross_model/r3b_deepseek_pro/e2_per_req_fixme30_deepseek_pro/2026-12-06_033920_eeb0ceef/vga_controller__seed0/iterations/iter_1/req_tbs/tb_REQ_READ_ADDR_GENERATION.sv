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

    // Clock generation: 50 MHz, period = 20 ns
    initial begin
        clk_50 = 0;
        forever #10 clk_50 = ~clk_50;
    end

    // Expected value computation functions
    function automatic [10:0] expected_read_addr(input integer hc, vc);
        if (hc < 400 && vc < 480) begin
            expected_read_addr = (hc/10) + (vc/10)*48;
        end else begin
            expected_read_addr = 11'd0;
        end
    endfunction

    function automatic [3:0] expected_R(input integer hc, vc);
        if (hc < 400 && vc < 480) begin
            expected_R = 4'd0;
        end else begin
            expected_R = 4'd10;
        end
    endfunction

    function automatic [3:0] expected_G(input integer hc, vc);
        if (hc < 400 && vc < 480) begin
            expected_G = 4'd0;
        end else begin
            expected_G = 4'd10;
        end
    endfunction

    function automatic [3:0] expected_B(input integer hc, vc);
        if (hc < 400 && vc < 480) begin
            expected_B = 4'd10;
        end else begin
            expected_B = 4'd10;
        end
    endfunction

    // Task to wait for N 25 MHz cycles (2*N 50 MHz cycles)
    task automatic wait_25mhz_cycles(input integer n);
        integer j;
        for (j = 0; j < n; j = j + 1) begin
            @(posedge clk_50);
            @(posedge clk_50);
        end
    endtask

    // Main test sequence
    initial begin
        integer h_total, v_total;
        integer h_count, v_count;
        integer monitor_hc, monitor_vc;
        integer frame_cycles;
        integer i;
        integer calib_count;
        reg [10:0] exp_addr;
        reg [3:0]  exp_R, exp_G, exp_B;

        // Initialize inputs
        reset_n   = 0;
        SW        = 9'd0;
        pixel     = 3'd0;
        read_data = 3'd0;

        // Apply reset
        wait_25mhz_cycles(10);
        reset_n = 1;
        wait_25mhz_cycles(10);

        // Auto-detect horizontal total by measuring HS period
        // Wait for falling edge of HS
        while (VGA_HS !== 1'b0) @(posedge clk_50);
        // Count 50 MHz cycles until next falling edge of HS
        h_count = 0;
        // Wait for HS to go high first
        while (VGA_HS !== 1'b1) @(posedge clk_50);
        // Now wait for next falling edge
        while (VGA_HS !== 1'b0) begin
            @(posedge clk_50);
            h_count = h_count + 1;
        end
        // h_count is in 50 MHz cycles; DUT uses 25 MHz, so divide by 2
        h_total = h_count / 2;
        $display("Detected horizontal total: %0d", h_total);

        // Auto-detect vertical total by counting HS pulses between VS falling edges
        // Wait for falling edge of VS
        while (VGA_VS !== 1'b0) @(posedge clk_50);
        // Wait for VS to go high
        while (VGA_VS !== 1'b1) @(posedge clk_50);
        // Now wait for next falling edge of VS, counting HS falling edges
        v_total = 0;
        while (VGA_VS !== 1'b0) begin
            // Wait for HS falling edge
            while (VGA_HS !== 1'b0) @(posedge clk_50);
            v_total = v_total + 1;
            // Wait for HS to go high again
            while (VGA_HS !== 1'b1) @(posedge clk_50);
        end
        $display("Detected vertical total: %0d", v_total);

        // Reset DUT again to start clean for the actual test
        reset_n = 0;
        wait_25mhz_cycles(5);
        reset_n = 1;
        wait_25mhz_cycles(5);

        // Find the start of the active region by detecting the first pixel
        // where VGA_R=0, VGA_G=0, VGA_B=10 (active pattern)
        calib_count = 0;
        while (!(VGA_R === 4'd0 && VGA_G === 4'd0 && VGA_B === 4'd10)) begin
            @(posedge clk_50);
            calib_count = calib_count + 1;
            if (calib_count > 2000000) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Could not find active region start");
            end
        end
        $display("Found active region start at 50 MHz cycle %0d", calib_count);

        // At this point, we are at the first active pixel (hc=0, vc=0)
        monitor_hc = 0;
        monitor_vc = 0;

        // Test two full frames
        frame_cycles = h_total * v_total;
        $display("Testing %0d cycles per frame", frame_cycles);

        // Test first frame
        for (i = 0; i < frame_cycles; i = i + 1) begin
            // Compute expected values
            exp_addr = expected_read_addr(monitor_hc, monitor_vc);
            exp_R    = expected_R(monitor_hc, monitor_vc);
            exp_G    = expected_G(monitor_hc, monitor_vc);
            exp_B    = expected_B(monitor_hc, monitor_vc);

            // Check read_addr
            if (read_addr !== exp_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Frame1 read_addr mismatch at hc=%0d, vc=%0d: got %0d, expected %0d",
                       monitor_hc, monitor_vc, read_addr, exp_addr);
            end

            // Check VGA outputs
            if (VGA_R !== exp_R || VGA_G !== exp_G || VGA_B !== exp_B) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Frame1 VGA mismatch at hc=%0d, vc=%0d: R=%0d (exp %0d), G=%0d (exp %0d), B=%0d (exp %0d)",
                       monitor_hc, monitor_vc, VGA_R, exp_R, VGA_G, exp_G, VGA_B, exp_B);
            end

            // Advance to next 25 MHz cycle
            @(posedge clk_50);
            @(posedge clk_50);

            // Update monitor counters
            monitor_hc = monitor_hc + 1;
            if (monitor_hc == h_total) begin
                monitor_hc = 0;
                monitor_vc = monitor_vc + 1;
                if (monitor_vc == v_total) begin
                    monitor_vc = 0;
                end
            end
        end

        $display("First frame passed. Testing second frame...");

        // Test second frame
        for (i = 0; i < frame_cycles; i = i + 1) begin
            exp_addr = expected_read_addr(monitor_hc, monitor_vc);
            exp_R    = expected_R(monitor_hc, monitor_vc);
            exp_G    = expected_G(monitor_hc, monitor_vc);
            exp_B    = expected_B(monitor_hc, monitor_vc);

            if (read_addr !== exp_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Frame2 read_addr mismatch at hc=%0d, vc=%0d: got %0d, expected %0d",
                       monitor_hc, monitor_vc, read_addr, exp_addr);
            end

            if (VGA_R !== exp_R || VGA_G !== exp_G || VGA_B !== exp_B) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Frame2 VGA mismatch at hc=%0d, vc=%0d: R=%0d (exp %0d), G=%0d (exp %0d), B=%0d (exp %0d)",
                       monitor_hc, monitor_vc, VGA_R, exp_R, VGA_G, exp_G, VGA_B, exp_B);
            end

            @(posedge clk_50);
            @(posedge clk_50);

            monitor_hc = monitor_hc + 1;
            if (monitor_hc == h_total) begin
                monitor_hc = 0;
                monitor_vc = monitor_vc + 1;
                if (monitor_vc == v_total) begin
                    monitor_vc = 0;
                end
            end
        end

        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end

endmodule
