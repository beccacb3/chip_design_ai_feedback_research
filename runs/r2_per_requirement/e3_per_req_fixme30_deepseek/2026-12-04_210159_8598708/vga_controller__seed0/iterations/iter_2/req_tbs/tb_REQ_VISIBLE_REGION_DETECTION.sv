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
    wire [10:0] dut_hc = dut.hc;
    wire [9:0] dut_vc = dut.vc;
    wire dut_vidon = dut.vidon;
    
    // Task to wait for specific position with polling approach
    task wait_for_position;
        input [10:0] target_hc;
        input [9:0] target_vc;
        integer timeout_count;
        begin
            timeout_count = 0;
            // Wait for the position, polling every clock cycle
            // Full frame at 25MHz = 800*525/25MHz = 16.8ms
            // Use 50ms timeout (50000 clock cycles at 1us per cycle)
            while (!(dut_hc == target_hc && dut_vc == target_vc)) begin
                @(posedge clk_50);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100000) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Timeout waiting for position hc=%0d, vc=%0d", target_hc, target_vc);
                end
            end
            // Wait for the 25MHz clock edge to ensure stable signals
            @(posedge clk_50);
            #1;
        end
    endtask
    
    // Task to check vidon at specific position
    task check_vidon_at_position;
        input [10:0] check_hc;
        input [9:0] check_vc;
        input expected_vidon;
        input [100:0] test_name;
        begin
            wait_for_position(check_hc, check_vc);
            
            if (dut_vidon !== expected_vidon) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon mismatch at hc=%0d, vc=%0d: expected %0b, got %0b (%s)", 
                       check_hc, check_vc, expected_vidon, dut_vidon, test_name);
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
        
        // Apply reset
        #20;
        reset_n = 1;
        #20;
        
        // Test 1: Visible region - start of visible area (0,0)
        $display("Test 1: Visible region at (0,0)");
        check_vidon_at_position(0, 0, 1'b1, "visible_start");
        
        // Test 2: Visible region - middle of visible area (320,240)
        $display("Test 2: Visible region at (320,240)");
        check_vidon_at_position(320, 240, 1'b1, "visible_middle");
        
        // Test 3: Visible region - last visible pixel (639,479)
        $display("Test 3: Visible region at (639,479)");
        check_vidon_at_position(639, 479, 1'b1, "visible_end");
        
        // Test 4: Non-visible region - hc=640 (first non-visible horizontal)
        $display("Test 4: Non-visible region at hc=640, vc=0");
        check_vidon_at_position(640, 0, 1'b0, "non_visible_h_start");
        
        // Test 5: Non-visible region - vc=480 (first non-visible vertical)
        $display("Test 5: Non-visible region at hc=0, vc=480");
        check_vidon_at_position(0, 480, 1'b0, "non_visible_v_start");
        
        // Test 6: Non-visible region - both out of bounds (799,524) - max reachable
        $display("Test 6: Non-visible region at (799,524)");
        check_vidon_at_position(799, 524, 1'b0, "non_visible_both");
        
        // Test 7: Boundary check - hc=639, vc=479 (last visible pixel)
        $display("Test 7: Boundary check at (639,479)");
        check_vidon_at_position(639, 479, 1'b1, "boundary_visible");
        
        // Test 8: Boundary check - hc=640, vc=479 (first non-visible horizontal)
        $display("Test 8: Boundary check at (640,479)");
        check_vidon_at_position(640, 479, 1'b0, "boundary_h_non_visible");
        
        // Test 9: Boundary check - hc=639, vc=480 (first non-visible vertical)
        $display("Test 9: Boundary check at (639,480)");
        check_vidon_at_position(639, 480, 1'b0, "boundary_v_non_visible");
        
        // Test 10: Multiple positions in visible region
        $display("Test 10: Multiple visible region positions");
        check_vidon_at_position(100, 100, 1'b1, "visible_100_100");
        check_vidon_at_position(500, 300, 1'b1, "visible_500_300");
        check_vidon_at_position(200, 400, 1'b1, "visible_200_400");
        
        // Test 11: Multiple positions in non-visible region
        $display("Test 11: Multiple non-visible region positions");
        check_vidon_at_position(700, 100, 1'b0, "non_visible_700_100");
        check_vidon_at_position(100, 500, 1'b0, "non_visible_100_500");
        check_vidon_at_position(750, 520, 1'b0, "non_visible_750_520");
        
        // Test 12: Verify vidon remains stable during visible region
        $display("Test 12: vidon stability in visible region");
        wait_for_position(300, 200);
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
        #100000000; // 100ms timeout
        $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Testbench timeout");
    end

endmodule
