module tb_REQ_HORIZONTAL_SYNC_TIMING;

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
    localparam CLK50_PERIOD = 20; // ns
    always #(CLK50_PERIOD/2) clk_50 = ~clk_50;

    // Task to wait for N 25 MHz cycles (i.e., 2*N clk_50 cycles)
    task wait_25mhz_cycles;
        input int N;
        repeat (N * 2) @(posedge clk_50);
    endtask

    // Task to apply reset
    task apply_reset;
        reset_n = 1'b0;
        repeat (5) @(posedge clk_50);
        reset_n = 1'b1;
        // After reset, DUT internal hc should be 0.
        // Wait a couple of 25 MHz cycles for reset to propagate
        wait_25mhz_cycles(2);
    endtask

    // Task to check VGA_HS against expected value based on hc
    task check_vga_hs;
        input integer hc;
        input string  region;
        reg expected_hs;
        // VGA_HS is active low during sync pulse (656 <= hc < 752)
        if (hc >= 656 && hc < 752)
            expected_hs = 1'b0;
        else
            expected_hs = 1'b1;

        if (VGA_HS !== expected_hs) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS mismatch at hc=%0d (region: %s). Expected %b, got %b",
                   hc, region, expected_hs, VGA_HS);
        end
    endtask

    // Task to check line end behavior at hc=799
    task check_line_end_reset;
        // After one 25 MHz cycle, hc should become 0
        wait_25mhz_cycles(1);
        // Check VGA_HS at hc=0 (visible region, should be high)
        check_vga_hs(0, "visible_region_start");
    endtask

    // Main test
    initial begin
        // Declare all local variables before any procedural statements
        integer hc;
        string  region;
        integer line_count;

        // Initialize signals
        clk_50 = 1'b0;
        reset_n = 1'b1;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Apply reset
        apply_reset();

        // Test multiple horizontal lines to cover all regions
        // We test 3 complete lines to ensure consistent behavior
        for (line_count = 0; line_count < 3; line_count++) begin
            // Walk through each hc value from 0 to 799
            for (hc = 0; hc < 800; hc++) begin
                // Determine region based on hc
                if (hc < 640)
                    region = "visible_region";
                else if (hc < 656)
                    region = "front_porch";
                else if (hc < 752)
                    region = "sync_pulse";
                else
                    region = "back_porch";

                // Check VGA_HS at this hc
                check_vga_hs(hc, region);

                // If hc == 799, check line end behavior
                if (hc == 799) begin
                    check_line_end_reset();
                    // After check_line_end_reset, we've advanced one 25 MHz cycle
                    // and hc should now be 0. The for loop will naturally exit
                    // since hc=799 is the last iteration.
                end else begin
                    // Advance one 25 MHz cycle for next hc
                    wait_25mhz_cycles(1);
                end
            end
        end

        // Additional explicit check: last_back_porch_count (hc=799)
        // We are now at the start of a line (hc=0 after the last line end reset).
        // Walk through to hc=799 one more time to explicitly verify back porch at 799.
        for (hc = 0; hc < 800; hc++) begin
            if (hc == 799) begin
                // At hc=799, we are in back porch region
                check_vga_hs(799, "last_back_porch_count");
                // Verify line end reset
                check_line_end_reset();
            end else begin
                wait_25mhz_cycles(1);
            end
        end

        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end

endmodule
