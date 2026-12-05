`timescale 1ns/1ps

module tb_REQ_READ_ADDR_GENERATION;
    // DUT interface signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation: 50MHz -> 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;

    // Test control
    integer hc, vc;
    reg [10:0] expected_addr;
    reg [11:0] expected_vid_data;
    reg [3:0] expected_r, expected_g, expected_b;
    reg [3:0] actual_r, actual_g, actual_b;
    reg [10:0] actual_addr;
    reg [11:0] actual_vid_data;

    // Task to check read_addr and vid_data at current position
    task check_position;
        input integer hc_pos;
        input integer vc_pos;
        begin
            // Wait for the DUT to process this position
            // The DUT updates on 25MHz clock edges (every 2 clk_50 cycles)
            // We sample after the rising edge of clk_50 that follows the 25MHz edge
            @(posedge clk_50);
            #1; // Small delay to avoid race conditions

            // Calculate expected values
            if (hc_pos < 400 && vc_pos < 480) begin
                expected_addr = (hc_pos / 10) + ((vc_pos / 10) * 48);
                expected_vid_data = 12'd10;
            end else begin
                expected_addr = 0;
                expected_vid_data = 12'b101010101010;
            end

            // Sample actual values
            actual_addr = read_addr;
            actual_r = VGA_R;
            actual_g = VGA_G;
            actual_b = VGA_B;
            actual_vid_data = {actual_r, actual_g, actual_b};

            // Check read_addr
            if (actual_addr !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] read_addr mismatch at hc=%0d, vc=%0d: expected %0d, got %0d", 
                       hc_pos, vc_pos, expected_addr, actual_addr);
            end

            // Check vid_data (via VGA_R, VGA_G, VGA_B)
            if (actual_vid_data !== expected_vid_data) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] vid_data mismatch at hc=%0d, vc=%0d: expected %0d, got %0d", 
                       hc_pos, vc_pos, expected_vid_data, actual_vid_data);
            end
        end
    endtask

    // Task to advance to a specific hc/vc position
    task advance_to_position;
        input integer target_hc;
        input integer target_vc;
        begin
            // Reset the DUT first
            reset_n = 0;
            @(negedge clk_50);
            reset_n = 1;
            
            // Wait for reset to complete
            repeat(4) @(posedge clk_50);
            
            // Advance through horizontal and vertical counts
            // The DUT uses 25MHz clock (every 2 clk_50 cycles)
            // We need to count 25MHz cycles
            integer cycles_needed;
            integer i;
            
            // Calculate total 25MHz cycles to reach target position
            // Each line is 800 cycles (from spec: hc counts 0-799)
            // vc increments after each full line
            cycles_needed = (target_vc * 800) + target_hc;
            
            // Advance through cycles
            for (i = 0; i < cycles_needed; i++) begin
                @(posedge clk_50);
                @(posedge clk_50); // Two 50MHz cycles = one 25MHz cycle
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for reset
        #100;
        reset_n = 1;
        #100;

        // Test 1: Active region - various positions
        $display("Testing active region positions...");
        
        // Test corner cases in active region
        advance_to_position(0, 0);
        check_position(0, 0);
        
        advance_to_position(399, 0);
        check_position(399, 0);
        
        advance_to_position(0, 479);
        check_position(0, 479);
        
        advance_to_position(399, 479);
        check_position(399, 479);
        
        // Test boundary positions
        advance_to_position(10, 10);
        check_position(10, 10);
        
        advance_to_position(9, 9);
        check_position(9, 9);
        
        advance_to_position(11, 11);
        check_position(11, 11);
        
        // Test positions that cross 10-pixel boundaries
        advance_to_position(19, 19);
        check_position(19, 19);
        
        advance_to_position(20, 20);
        check_position(20, 20);
        
        advance_to_position(99, 99);
        check_position(99, 99);
        
        advance_to_position(100, 100);
        check_position(100, 100);
        
        // Test positions at vertical boundaries
        advance_to_position(0, 470);
        check_position(0, 470);
        
        advance_to_position(399, 470);
        check_position(399, 470);
        
        // Test 2: Inactive region - hc >= 400
        $display("Testing inactive region (hc >= 400)...");
        
        advance_to_position(400, 0);
        check_position(400, 0);
        
        advance_to_position(799, 0);
        check_position(799, 0);
        
        advance_to_position(400, 479);
        check_position(400, 479);
        
        advance_to_position(799, 479);
        check_position(799, 479);
        
        // Test 3: Inactive region - vc >= 480
        $display("Testing inactive region (vc >= 480)...");
        
        advance_to_position(0, 480);
        check_position(0, 480);
        
        advance_to_position(399, 480);
        check_position(399, 480);
        
        advance_to_position(0, 524);
        check_position(0, 524);
        
        advance_to_position(399, 524);
        check_position(399, 524);
        
        // Test 4: Both hc >= 400 and vc >= 480
        $display("Testing inactive region (both out of range)...");
        
        advance_to_position(400, 480);
        check_position(400, 480);
        
        advance_to_position(799, 524);
        check_position(799, 524);
        
        // Test 5: Random positions in active region
        $display("Testing random active positions...");
        
        advance_to_position(123, 45);
        check_position(123, 45);
        
        advance_to_position(234, 345);
        check_position(234, 345);
        
        advance_to_position(345, 123);
        check_position(345, 123);
        
        advance_to_position(77, 456);
        check_position(77, 456);
        
        // Test 6: Verify read_addr formula precisely
        $display("Testing read_addr formula precision...");
        
        // Test at exact multiples of 10
        advance_to_position(10, 10);
        check_position(10, 10);
        
        advance_to_position(20, 20);
        check_position(20, 20);
        
        advance_to_position(30, 30);
        check_position(30, 30);
        
        advance_to_position(40, 40);
        check_position(40, 40);
        
        // Test at positions just before multiples of 10
        advance_to_position(9, 9);
        check_position(9, 9);
        
        advance_to_position(19, 19);
        check_position(19, 19);
        
        advance_to_position(29, 29);
        check_position(29, 29);
        
        // Test at positions just after multiples of 10
        advance_to_position(11, 11);
        check_position(11, 11);
        
        advance_to_position(21, 21);
        check_position(21, 21);
        
        advance_to_position(31, 31);
        check_position(31, 31);
        
        // Test maximum read_addr value
        advance_to_position(399, 479);
        check_position(399, 479);
        
        // Test minimum read_addr value
        advance_to_position(0, 0);
        check_position(0, 0);
        
        // Test 7: Verify inactive region vid_data
        $display("Testing inactive region vid_data...");
        
        // Check that vid_data is 12'b101010101010 in inactive regions
        advance_to_position(400, 0);
        check_position(400, 0);
        
        advance_to_position(0, 480);
        check_position(0, 480);
        
        advance_to_position(500, 500);
        check_position(500, 500);
        
        // Test 8: Verify active region vid_data
        $display("Testing active region vid_data...");
        
        // Check that vid_data is 12'd10 in active regions
        advance_to_position(0, 0);
        check_position(0, 0);
        
        advance_to_position(399, 479);
        check_position(399, 479);
        
        advance_to_position(200, 200);
        check_position(200, 200);
        
        // Test 9: Verify read_addr is 0 in inactive regions
        $display("Testing read_addr zero in inactive regions...");
        
        advance_to_position(400, 0);
        check_position(400, 0);
        
        advance_to_position(0, 480);
        check_position(0, 480);
        
        advance_to_position(799, 524);
        check_position(799, 524);
        
        // Test 10: Verify read_addr formula for various vc values
        $display("Testing read_addr formula for various vc values...");
        
        // Test vc = 0
        advance_to_position(0, 0);
        check_position(0, 0);
        
        advance_to_position(10, 0);
        check_position(10, 0);
        
        advance_to_position(399, 0);
        check_position(399, 0);
        
        // Test vc = 10
        advance_to_position(0, 10);
        check_position(0, 10);
        
        advance_to_position(10, 10);
        check_position(10, 10);
        
        advance_to_position(399, 10);
        check_position(399, 10);
        
        // Test vc = 100
        advance_to_position(0, 100);
        check_position(0, 100);
        
        advance_to_position(10, 100);
        check_position(10, 100);
        
        advance_to_position(399, 100);
        check_position(399, 100);
        
        // Test vc = 470
        advance_to_position(0, 470);
        check_position(0, 470);
        
        advance_to_position(10, 470);
        check_position(10, 470);
        
        advance_to_position(399, 470);
        check_position(399, 470);
        
        // Test vc = 479
        advance_to_position(0, 479);
        check_position(0, 479);
        
        advance_to_position(10, 479);
        check_position(10, 479);
        
        advance_to_position(399, 479);
        check_position(399, 479);
        
        // All tests passed
        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end

endmodule
