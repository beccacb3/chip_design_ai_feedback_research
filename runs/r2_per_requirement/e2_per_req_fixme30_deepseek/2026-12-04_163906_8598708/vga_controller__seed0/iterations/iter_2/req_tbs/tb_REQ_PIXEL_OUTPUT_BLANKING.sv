`timescale 1ns/1ps

module tb_REQ_PIXEL_OUTPUT_BLANKING;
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
    
    // Testbench control
    integer cycle_count;
    integer hc_count;
    integer vc_count;
    reg [3:0] expected_R, expected_G, expected_B;
    
    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .SW(SW),
        .pixel(pixel),
        .read_data(read_data),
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
    
    // Task to check RGB outputs during blanking
    task check_blanking_rgb;
        input [31:0] cycle;
        begin
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during blanking at cycle %0d: R=%h G=%h B=%h", 
                       cycle, VGA_R, VGA_G, VGA_B);
            end
        end
    endtask
    
    // Task to check RGB outputs during visible region
    task check_visible_rgb;
        input [31:0] cycle;
        begin
            // During visible region, outputs should not be all zero
            if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs all zero during visible region at cycle %0d", cycle);
            end
        end
    endtask
    
    // Task to track position and check RGB
    task check_position_rgb;
        input [31:0] cycle;
        begin
            // Determine if in visible region based on tracked counters
            // Visible: hc < 640 and vc < 480
            if (hc_count < 640 && vc_count < 480) begin
                check_visible_rgb(cycle);
            end else begin
                check_blanking_rgb(cycle);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'h000;
        pixel = 3'b000;
        read_data = 3'b000;
        hc_count = 0;
        vc_count = 0;
        
        // Reset sequence
        #30;
        reset_n = 1;
        #20;
        
        // Test 1: Check blanking during horizontal and vertical blanking
        $display("Testing blanking periods...");
        
        // Run for multiple frames to cover all blanking scenarios
        for (cycle_count = 0; cycle_count < 420000; cycle_count++) begin
            #20; // Wait for clock edge
            
            // Check RGB based on tracked position
            check_position_rgb(cycle_count);
            
            // Update position tracking
            // Horizontal counter: 0-799 (800 total per line)
            // Visible: 0-639, Front porch: 640-655, Sync: 656-751, Back porch: 752-799
            hc_count = hc_count + 1;
            if (hc_count >= 800) begin
                hc_count = 0;
                // Vertical counter: 0-524 (525 total lines)
                // Visible: 0-479, Front porch: 480-489, Sync: 490-491, Back porch: 492-524
                vc_count = vc_count + 1;
                if (vc_count >= 525) begin
                    vc_count = 0;
                end
            end
        end
        
        // Test 2: Verify visible region has non-zero RGB
        $display("Testing visible region with pattern...");
        
        // Reset and restart
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        hc_count = 0;
        vc_count = 0;
        
        // Run through visible region and verify RGB outputs are non-zero
        for (cycle_count = 0; cycle_count < 200000; cycle_count++) begin
            #20;
            
            // Check RGB based on tracked position
            check_position_rgb(cycle_count);
            
            // Update position tracking
            hc_count = hc_count + 1;
            if (hc_count >= 800) begin
                hc_count = 0;
                vc_count = vc_count + 1;
                if (vc_count >= 525) begin
                    vc_count = 0;
                end
            end
        end
        
        // Test 3: Specific blanking period checks
        $display("Testing specific blanking periods...");
        
        // Reset and run through specific timing points
        reset_n = 0;
        #30;
        reset_n = 1;
        #20;
        hc_count = 0;
        vc_count = 0;
        
        // Check horizontal front porch (hc 640-655)
        // Check horizontal sync (hc 656-751)
        // Check horizontal back porch (hc 752-799)
        // Check vertical blanking (vc 480-524)
        
        for (cycle_count = 0; cycle_count < 420000; cycle_count++) begin
            #20;
            
            // Check RGB based on tracked position
            check_position_rgb(cycle_count);
            
            // Update position tracking
            hc_count = hc_count + 1;
            if (hc_count >= 800) begin
                hc_count = 0;
                vc_count = vc_count + 1;
                if (vc_count >= 525) begin
                    vc_count = 0;
                end
            end
        end
        
        // Test 4: Edge case - reset state
        $display("Testing reset state...");
        
        reset_n = 0;
        #30;
        
        // During reset, all outputs should be zero
        if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during reset");
        end
        
        reset_n = 1;
        #20;
        
        // Test 5: Random sampling during operation
        $display("Testing random sampling during operation...");
        
        // Run for a while and sample at various points
        hc_count = 0;
        vc_count = 0;
        
        for (cycle_count = 0; cycle_count < 50000; cycle_count++) begin
            #20;
            
            // Check RGB based on tracked position
            check_position_rgb(cycle_count);
            
            // Update position tracking
            hc_count = hc_count + 1;
            if (hc_count >= 800) begin
                hc_count = 0;
                vc_count = vc_count + 1;
                if (vc_count >= 525) begin
                    vc_count = 0;
                end
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk_50) begin
        // Additional continuous monitoring
        if (reset_n === 1'b1) begin
            // Check if we're in blanking based on sync signals
            if (VGA_HS === 1'b0 || VGA_VS === 1'b0) begin
                if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB non-zero during blanking at time %0t", $time);
                end
            end
        end
    end
    
endmodule
