module tb_REQ_VISIBLE_REGION_DETECTION;
    // DUT interface signals
    logic reset_n;
    logic clk_50;
    logic [8:0] SW;
    logic [2:0] pixel;
    logic [2:0] read_data;
    logic [3:0] VGA_R;
    logic [3:0] VGA_G;
    logic [3:0] VGA_B;
    logic [9:0] LEDR;
    logic VGA_VS;
    logic VGA_HS;
    logic [10:0] read_addr;
    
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
    
    // Testbench constants
    localparam H_VISIBLE = 640;
    localparam V_VISIBLE = 480;
    localparam H_TOTAL = 800;
    localparam V_TOTAL = 525;
    
    // Internal signal tracking
    logic [10:0] hc_count;
    logic [10:0] vc_count;
    logic vidon_expected;
    
    // Task to check vidon at current position
    task check_vidon_at_position(input [10:0] expected_hc, input [10:0] expected_vc, input string scenario);
        // Wait for DUT to reach the specified position
        // Use a timeout to prevent infinite waiting
        fork
            begin
                wait (dut.hc == expected_hc && dut.vc == expected_vc);
            end
            begin
                #100000; // 100us timeout
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] %s: Timeout waiting for hc=%0d vc=%0d", 
                       scenario, expected_hc, expected_vc);
            end
        join_any
        disable fork;
        
        // Sample after the clock edge to avoid race conditions
        @(negedge clk_50);
        
        // Check vidon
        if (expected_hc < H_VISIBLE && expected_vc < V_VISIBLE) begin
            if (dut.vidon !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] %s: hc=%0d vc=%0d should have vidon=1, got vidon=%b", 
                       scenario, expected_hc, expected_vc, dut.vidon);
            end
        end else begin
            if (dut.vidon !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] %s: hc=%0d vc=%0d should have vidon=0, got vidon=%b", 
                       scenario, expected_hc, expected_vc, dut.vidon);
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
        
        // Reset the DUT
        #20;
        reset_n = 1;
        
        // Wait for reset to propagate and DUT to start
        #40;
        
        // Test 1: Visible region - start of frame (hc=0, vc=0)
        check_vidon_at_position(0, 0, "visible_region_start");
        
        // Test 2: Visible region - middle of frame
        check_vidon_at_position(320, 240, "visible_region_middle");
        
        // Test 3: Visible region - last visible pixel (hc=639, vc=479)
        check_vidon_at_position(639, 479, "visible_region_last_pixel");
        
        // Test 4: Non-visible region - horizontal boundary (hc=640, vc=0)
        check_vidon_at_position(640, 0, "non_visible_h_boundary");
        
        // Test 5: Non-visible region - horizontal non-visible (hc=700, vc=0)
        check_vidon_at_position(700, 0, "non_visible_h_region");
        
        // Test 6: Non-visible region - vertical boundary (hc=0, vc=480)
        check_vidon_at_position(0, 480, "non_visible_v_boundary");
        
        // Test 7: Non-visible region - vertical non-visible (hc=0, vc=500)
        check_vidon_at_position(0, 500, "non_visible_v_region");
        
        // Test 8: Non-visible region - both out of bounds (hc=700, vc=500)
        check_vidon_at_position(700, 500, "non_visible_both");
        
        // Test 9: Visible region - hc=639, vc=0 (last pixel of first line)
        check_vidon_at_position(639, 0, "visible_h_boundary");
        
        // Test 10: Visible region - hc=0, vc=479 (first pixel of last line)
        check_vidon_at_position(0, 479, "visible_v_boundary");
        
        // Test 11: Non-visible region - hc=640, vc=479 (horizontal boundary at last line)
        check_vidon_at_position(640, 479, "non_visible_h_boundary_last_line");
        
        // Test 12: Non-visible region - hc=639, vc=480 (vertical boundary at last pixel)
        check_vidon_at_position(639, 480, "non_visible_v_boundary_last_pixel");
        
        // Test 13: Verify vidon remains high throughout visible region
        // Sample multiple points in visible region
        check_vidon_at_position(100, 100, "visible_sample_1");
        check_vidon_at_position(500, 300, "visible_sample_2");
        check_vidon_at_position(600, 400, "visible_sample_3");
        
        // Test 14: Verify vidon remains low throughout non-visible region
        check_vidon_at_position(650, 100, "non_visible_sample_1");
        check_vidon_at_position(750, 300, "non_visible_sample_2");
        check_vidon_at_position(100, 490, "non_visible_sample_3");
        
        // Test 15: Check after frame wrap-around (new frame starts)
        // Wait for a complete frame to pass
        // Frame is 800*525 = 420000 pixels = 840000 clock cycles at 50MHz
        // We've already advanced some, so wait for the next frame start
        fork
            begin
                wait (dut.hc == 0 && dut.vc == 0);
            end
            begin
                #1000000; // 1ms timeout
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Timeout waiting for new frame start");
            end
        join_any
        disable fork;
        
        @(negedge clk_50);
        
        // Should be visible at start of new frame
        if (dut.vidon !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] New frame start should have vidon=1");
        end
        
        // All tests passed
        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end
    
    // Continuous monitor to catch any unexpected vidon behavior
    // This provides additional coverage beyond the specific test points
    always @(negedge clk_50) begin
        // Skip during reset
        if (reset_n) begin
            // Check vidon against expected condition
            if (dut.hc < H_VISIBLE && dut.vc < V_VISIBLE) begin
                if (dut.vidon !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Continuous check: hc=%0d vc=%0d in visible region but vidon=%b", 
                           dut.hc, dut.vc, dut.vidon);
                end
            end else begin
                if (dut.vidon !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Continuous check: hc=%0d vc=%0d in non-visible region but vidon=%b", 
                           dut.hc, dut.vc, dut.vidon);
                end
            end
        end
    end
    
endmodule
