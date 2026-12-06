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
    task automatic apply_reset;
        input logic rst_val;
        begin
            reset_n = rst_val;
            repeat(5) @(posedge clk_50);
        end
    endtask

    // Task to check LEDR against expected values
    task automatic check_ledr;
        input [8:0] exp_sw;
        input       exp_rst;
        input [255:0] context;
        begin
            // LEDR[8:0] should mirror SW[8:0]
            if (LEDR[8:0] !== exp_sw) begin
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s: LEDR[8:0] mismatch. Expected %b, got %b",
                       context, exp_sw, LEDR[8:0]);
            end
            // LEDR[9] should reflect reset_n
            if (LEDR[9] !== exp_rst) begin
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s: LEDR[9] mismatch. Expected %b, got %b",
                       context, exp_rst, LEDR[9]);
            end
        end
    endtask

    // Test stimulus
    initial begin
        // Initialize inputs
        clk_50    = 0;
        reset_n   = 1;
        SW        = 9'b0;
        pixel     = 3'b0;
        read_data = 3'b0;

        // Apply reset
        apply_reset(1'b0);

        // ------------------------------------------------------------
        // Test 1: Check LEDR after reset (reset_n = 0)
        // LEDR[9] should be 0 (reset active low, so LEDR[9] = reset_n = 0)
        // LEDR[8:0] should mirror SW (currently 0)
        // ------------------------------------------------------------
        check_ledr(9'b0, 1'b0, "After reset (reset_n=0)");

        // Release reset
        apply_reset(1'b1);

        // ------------------------------------------------------------
        // Test 2: Check LEDR after reset release (reset_n = 1)
        // LEDR[9] should be 1
        // LEDR[8:0] should still mirror SW (0)
        // ------------------------------------------------------------
        check_ledr(9'b0, 1'b1, "After reset release (reset_n=1)");

        // ------------------------------------------------------------
        // Test 3: Switch status - test various SW patterns
        // ------------------------------------------------------------
        // Test all-ones pattern
        SW = 9'h1FF;
        repeat(5) @(posedge clk_50);
        check_ledr(9'h1FF, 1'b1, "SW all ones");

        // Test alternating pattern
        SW = 9'h155;
        repeat(5) @(posedge clk_50);
        check_ledr(9'h155, 1'b1, "SW pattern 0x155");

        // Test another alternating pattern
        SW = 9'h0AA;
        repeat(5) @(posedge clk_50);
        check_ledr(9'h0AA, 1'b1, "SW pattern 0x0AA");

        // Test walking-ones pattern
        begin
            integer i;
            for (i = 0; i < 9; i = i + 1) begin
                SW = 9'(1 << i);
                repeat(5) @(posedge clk_50);
                check_ledr(SW, 1'b1, "SW walking one");
            end
        end

        // Test walking-zeros pattern
        begin
            integer i;
            for (i = 0; i < 9; i = i + 1) begin
                SW = ~(9'(1 << i));
                repeat(5) @(posedge clk_50);
                check_ledr(SW, 1'b1, "SW walking zero");
            end
        end

        // Test random patterns
        SW = 9'h123;
        repeat(5) @(posedge clk_50);
        check_ledr(9'h123, 1'b1, "SW pattern 0x123");

        SW = 9'h1C7;
        repeat(5) @(posedge clk_50);
        check_ledr(9'h1C7, 1'b1, "SW pattern 0x1C7");

        // ------------------------------------------------------------
        // Test 4: Reset status - verify LEDR[9] tracks reset_n
        // while SW is non-zero
        // ------------------------------------------------------------
        SW = 9'h0AA;
        repeat(5) @(posedge clk_50);
        check_ledr(9'h0AA, 1'b1, "Before reset with SW=0x0AA");

        // Assert reset
        apply_reset(1'b0);
        check_ledr(9'h0AA, 1'b0, "During reset (reset_n=0) with SW=0x0AA");

        // Change SW during reset
        SW = 9'h155;
        repeat(5) @(posedge clk_50);
        check_ledr(9'h155, 1'b0, "During reset with changed SW=0x155");

        // Release reset
        apply_reset(1'b1);
        check_ledr(9'h155, 1'b1, "After reset release with SW=0x155");

        // ------------------------------------------------------------
        // Test 5: Toggle reset multiple times with different SW values
        // ------------------------------------------------------------
        SW = 9'h0FF;
        repeat(5) @(posedge clk_50);
        check_ledr(9'h0FF, 1'b1, "Before reset toggle, SW=0x0FF");

        apply_reset(1'b0);
        check_ledr(9'h0FF, 1'b0, "Reset asserted, SW=0x0FF");

        SW = 9'h000;
        repeat(5) @(posedge clk_50);
        check_ledr(9'h000, 1'b0, "Reset asserted, SW changed to 0x000");

        apply_reset(1'b1);
        check_ledr(9'h000, 1'b1, "Reset released, SW=0x000");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        $finish;
    end

endmodule
