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

    // Task to apply reset and wait for a few clock cycles
    task automatic apply_reset(input logic reset_value);
        reset_n = reset_value;
        // Wait a few clock edges to allow DUT to settle
        repeat(5) @(posedge clk_50);
    endtask

    // Task to check LEDR[8:0] against SW[8:0]
    task automatic check_led_sw_match();
        if (LEDR[8:0] !== SW[8:0]) begin
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[8:0] (0x%h) does not match SW[8:0] (0x%h)",
                   LEDR[8:0], SW[8:0]);
        end
    endtask

    // Task to check LEDR[9] against reset_n
    task automatic check_led_reset_match();
        if (LEDR[9] !== reset_n) begin
            $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[9] (%b) does not match reset_n (%b)",
                   LEDR[9], reset_n);
        end
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize inputs
        clk_50    = 0;
        reset_n   = 1;
        SW        = 9'h000;
        pixel     = 3'b000;
        read_data = 3'b000;

        // Apply reset (active low)
        apply_reset(1'b0);

        // ------------------------------------------------------------
        // Test 1: Check LEDR after reset (reset_n = 0)
        // LEDR[9] should be 0, LEDR[8:0] should match SW[8:0]
        // ------------------------------------------------------------
        SW = 9'h0AA;
        @(posedge clk_50);
        #1; // small delay to avoid race
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 2: Release reset (reset_n = 1)
        // LEDR[9] should become 1, LEDR[8:0] should still match SW
        // ------------------------------------------------------------
        apply_reset(1'b1);
        SW = 9'h155;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 3: Change SW to all zeros
        // ------------------------------------------------------------
        SW = 9'h000;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 4: Change SW to all ones
        // ------------------------------------------------------------
        SW = 9'h1FF;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 5: Change SW to alternating pattern (0x155)
        // ------------------------------------------------------------
        SW = 9'h155;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 6: Assert reset again while SW is non-zero
        // LEDR[9] should go to 0, LEDR[8:0] should still match SW
        // ------------------------------------------------------------
        apply_reset(1'b0);
        SW = 9'h0AA;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 7: Release reset again
        // ------------------------------------------------------------
        apply_reset(1'b1);
        SW = 9'h0F0;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 8: Random SW values with reset_n = 1
        // ------------------------------------------------------------
        for (int i = 0; i < 10; i++) begin
            SW = $urandom_range(0, 511);
            @(posedge clk_50);
            #1;
            check_led_sw_match();
            check_led_reset_match();
        end

        // ------------------------------------------------------------
        // Test 9: Random SW values with reset_n = 0
        // ------------------------------------------------------------
        apply_reset(1'b0);
        for (int i = 0; i < 10; i++) begin
            SW = $urandom_range(0, 511);
            @(posedge clk_50);
            #1;
            check_led_sw_match();
            check_led_reset_match();
        end

        // All tests passed
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        $finish;
    end

endmodule
