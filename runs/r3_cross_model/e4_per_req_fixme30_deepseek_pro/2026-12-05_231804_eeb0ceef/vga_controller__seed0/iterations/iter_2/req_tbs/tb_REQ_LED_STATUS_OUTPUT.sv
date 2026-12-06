module tb_REQ_LED_STATUS_OUTPUT;

    // DUT interface signals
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

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // Task to apply reset
    task apply_reset;
        input reset_value;
    begin
        reset_n = reset_value;
        @(posedge clk_50);
        #1; // small delay to avoid race
    end
    endtask

    // Task to set switches and check LEDR
    task check_ledr;
        input [8:0] sw_val;
        input       expected_ledr9;
    begin
        SW = sw_val;
        @(posedge clk_50);
        #1; // allow outputs to settle

        // Check LEDR[8:0] mirrors SW[8:0]
        if (LEDR[8:0] !== sw_val) begin
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[8:0] mismatch. SW=%b, LEDR[8:0]=%b",
                   sw_val, LEDR[8:0]);
        end

        // Check LEDR[9] reflects reset_n
        if (LEDR[9] !== expected_ledr9) begin
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[9] mismatch. reset_n=%b, LEDR[9]=%b",
                   reset_n, LEDR[9]);
        end
    end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        clk_50   = 0;
        reset_n  = 1;
        SW       = 9'b0;
        pixel    = 3'b0;
        read_data = 3'b0;

        // Apply reset
        apply_reset(1'b0);
        apply_reset(1'b1);

        // ------------------------------------------------------------
        // Scenario: reset_status
        // LEDR[9] should reflect reset_n state
        // ------------------------------------------------------------

        // Test with reset_n = 1 (inactive)
        check_ledr(9'b0, 1'b1);

        // Test with reset_n = 0 (active)
        apply_reset(1'b0);
        check_ledr(9'b0, 1'b0);

        // Release reset
        apply_reset(1'b1);
        check_ledr(9'b0, 1'b1);

        // ------------------------------------------------------------
        // Scenario: switch_status
        // LEDR[8:0] should mirror SW[8:0] for various patterns
        // ------------------------------------------------------------

        // Walking ones pattern
        begin
            integer i;
            for (i = 0; i < 9; i = i + 1) begin
                check_ledr(9'(1 << i), 1'b1);
            end
        end

        // Walking zeros pattern
        begin
            integer i;
            for (i = 0; i < 9; i = i + 1) begin
                check_ledr(~(9'(1 << i)), 1'b1);
            end
        end

        // All ones
        check_ledr(9'h1FF, 1'b1);

        // All zeros
        check_ledr(9'h000, 1'b1);

        // Alternating pattern 1: 0b101010101
        check_ledr(9'b101010101, 1'b1);

        // Alternating pattern 2: 0b010101010
        check_ledr(9'b010101010, 1'b1);

        // Random patterns
        check_ledr(9'b110011001, 1'b1);
        check_ledr(9'b001100110, 1'b1);
        check_ledr(9'b111100000, 1'b1);
        check_ledr(9'b000011111, 1'b1);

        // Verify LEDR[9] still correct after many switch changes
        check_ledr(9'b101010101, 1'b1);

        // Assert reset and verify both LEDR[9] and LEDR[8:0] simultaneously
        apply_reset(1'b0);
        check_ledr(9'b111111111, 1'b0);
        check_ledr(9'b000000000, 1'b0);

        // Release reset and verify
        apply_reset(1'b1);
        check_ledr(9'b000000000, 1'b1);

        // Final pass message
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        $finish;
    end

endmodule
