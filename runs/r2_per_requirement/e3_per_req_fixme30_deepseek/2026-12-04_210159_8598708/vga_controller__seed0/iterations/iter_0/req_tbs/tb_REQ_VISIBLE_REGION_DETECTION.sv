`timescale 1ns/1ps

module tb_REQ_VISIBLE_REGION_DETECTION;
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
    
    // Internal signals for monitoring
    reg [10:0] hc;
    reg [9:0] vc;
    reg vidon;
    
    // Clock generation
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 50MHz clock
    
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
    
    // Monitor internal signals from DUT (using hierarchical reference)
    // Note: This is for verification only, not modifying DUT
    wire [10:0] dut_hc = dut.hc;
    wire [9:0] dut_vc = dut.vc;
    wire dut_vidon = dut.vidon;
    
    // Task to check vidon at specific hc, vc positions
    task check_vidon;
        input [10:0] check_hc;
        input [9:0] check_vc;
        input expected_vidon;
        input [100:0] test_name;
        begin
            // Wait for the DUT to reach the specified position
            // This is done by waiting for the counters to match
            wait (dut_hc == check_hc && dut_vc == check_vc);
            #1; // Small delay to let signals settle
            
            if (dut_vidon !== expected_vidon) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon mismatch at hc=%0d, vc=%0d: expected %0b, got %0b (%s)", 
                       check_hc, check_vc, expected_vidon, dut_vidon, test_name);
            end
        end
    endtask
    
    // Task to wait for specific position
    task wait_for_position;
        input [10:0] target_hc;
        input [9:0] target_vc;
        begin
            // Wait for the position, with timeout protection
            fork
                begin
                    wait (dut_hc == target_hc && dut_vc == target_vc);
                end
                begin
                    #100000; // Timeout after 100us
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Timeout waiting for position hc=%0d, vc=%0d", target_hc, target_vc);
                end
            join_any
            disable fork;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Apply reset
        #20;
        reset_n = 1;
        #20;
        
        // Test 1: Visible region - start of visible area (0,0)
        $display("Test 1: Visible region at (0,0)");
        wait_for_position(0, 0);
        #1;
        if (dut_vidon !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted at (0,0)");
        end
        
        // Test 2: Visible region - middle of visible area (320,240)
        $display("Test 2: Visible region at (320,240)");
        wait_for_position(320, 240);
        #1;
        if (dut_vidon !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted at (320,240)");
        end
        
        // Test 3: Visible region - last visible pixel (639,479)
        $display("Test 3: Visible region at (639,479)");
        wait_for_position(639, 479);
        #1;
        if (dut_vidon !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted at (639,479)");
        end
        
        // Test 4: Non-visible region - hc=640 (first non-visible horizontal)
        $display("Test 4: Non-visible region at hc=640, vc=0");
        wait_for_position(640, 0);
        #1;
        if (dut_vidon !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted at (640,0)");
        end
        
        // Test 5: Non-visible region - vc=480 (first non-visible vertical)
        $display("Test 5: Non-visible region at hc=0, vc=480");
        wait_for_position(0, 480);
        #1;
        if (dut_vidon !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted at (0,480)");
        end
        
        // Test 6: Non-visible region - both out of bounds (800,525)
        $display("Test 6: Non-visible region at (800,525)");
        wait_for_position(800, 525);
        #1;
        if (dut_vidon !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted at (800,525)");
        end
        
        // Test 7: Boundary check - hc=639, vc=479 (last visible pixel)
        $display("Test 7: Boundary check at (639,479)");
        wait_for_position(639, 479);
        #1;
        if (dut_vidon !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted at boundary (639,479)");
        end
        
        // Test 8: Boundary check - hc=640, vc=479 (first non-visible horizontal)
        $display("Test 8: Boundary check at (640,479)");
        wait_for_position(640, 479);
        #1;
        if (dut_vidon !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted at boundary (640,479)");
        end
        
        // Test 9: Boundary check - hc=639, vc=480 (first non-visible vertical)
        $display("Test 9: Boundary check at (639,480)");
        wait_for_position(639, 480);
        #1;
        if (dut_vidon !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted at boundary (639,480)");
        end
        
        // Test 10: Multiple positions in visible region
        $display("Test 10: Multiple visible region positions");
        // Check several positions in visible region
        wait_for_position(100, 100);
        #1;
        if (dut_vidon !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted at (100,100)");
        end
        
        wait_for_position(500, 300);
        #1;
        if (dut_vidon !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted at (500,300)");
        end
        
        wait_for_position(200, 400);
        #1;
        if (dut_vidon !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted at (200,400)");
        end
        
        // Test 11: Multiple positions in non-visible region
        $display("Test 11: Multiple non-visible region positions");
        wait_for_position(700, 100);
        #1;
        if (dut_vidon !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted at (700,100)");
        end
        
        wait_for_position(100, 500);
        #1;
        if (dut_vidon !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted at (100,500)");
        end
        
        wait_for_position(900, 600);
        #1;
        if (dut_vidon !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted at (900,600)");
        end
        
        // Test 12: Verify vidon remains stable during visible region
        $display("Test 12: vidon stability in visible region");
        wait_for_position(300, 200);
        #1;
        if (dut_vidon !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted at (300,200)");
        end
        #5;
        if (dut_vidon !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon changed during visible region");
        end
        
        // Test 13: Verify vidon remains deasserted during non-visible region
        $display("Test 13: vidon stability in non-visible region");
        wait_for_position(700, 500);
        #1;
        if (dut_vidon !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted at (700,500)");
        end
        #5;
        if (dut_vidon !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon changed during non-visible region");
        end
        
        // All tests passed
        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end
    
    // Watchdog timer
    initial begin
        #1000000; // 1ms timeout
        $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Testbench timeout");
    end

endmodule
