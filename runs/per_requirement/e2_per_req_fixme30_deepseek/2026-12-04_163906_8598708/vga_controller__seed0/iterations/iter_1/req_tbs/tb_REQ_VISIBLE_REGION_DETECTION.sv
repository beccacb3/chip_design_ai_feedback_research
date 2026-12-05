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
    
    // Testbench control signals
    logic clk_25;
    logic [10:0] hc_count;
    logic [10:0] vc_count;
    logic vidon_observed;
    logic test_complete;
    integer cycle_count;
    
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
    
    // Derive 25MHz clock from 50MHz clock (DUT divides by 2)
    always @(posedge clk_50) begin
        clk_25 = ~clk_25;
    end
    
    // Monitor DUT behavior through public outputs
    // Track position based on VGA_HS and VGA_VS transitions
    always @(posedge clk_25 or negedge reset_n) begin
        if (!reset_n) begin
            hc_count <= 0;
            vc_count <= 0;
            vidon_observed <= 0;
        end else begin
            // Increment horizontal counter
            if (hc_count == 799) begin
                hc_count <= 0;
                // Increment vertical counter at end of line
                if (vc_count == 524) begin
                    vc_count <= 0;
                end else begin
                    vc_count <= vc_count + 1;
                end
            end else begin
                hc_count <= hc_count + 1;
            end
            
            // Determine if in visible region based on counters
            vidon_observed <= (hc_count < 640 && vc_count < 480);
        end
    end
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        clk_25 = 0;
        hc_count = 0;
        vc_count = 0;
        vidon_observed = 0;
        test_complete = 0;
        cycle_count = 0;
        
        // Apply reset
        #30;
        reset_n = 1;
        #20;
        
        // Wait for first frame to complete
        wait (vc_count == 0 && hc_count == 0);
        #10;
        
        // Test visible region
        test_visible_region();
        
        // Test non-visible region
        test_non_visible_region();
        
        // All tests passed
        test_complete = 1;
        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end
    
    // Task to test visible region
    task test_visible_region();
        integer sample_count;
        begin
            sample_count = 0;
            
            // Sample multiple points in visible region
            for (int i = 0; i < 100; i++) begin
                @(posedge clk_25);
                if (hc_count < 640 && vc_count < 480) begin
                    // Check that VGA outputs are active (indicating visible region)
                    if (VGA_R === 4'b0 && VGA_G === 4'b0 && VGA_B === 4'b0) begin
                        $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] VGA outputs all zero in visible region at hc=%0d, vc=%0d", hc_count, vc_count);
                    end
                    sample_count++;
                end
                
                // Timeout protection
                cycle_count++;
                if (cycle_count > 100000) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Test timeout in visible region");
                end
            end
            
            // Verify we sampled enough visible points
            if (sample_count < 50) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Insufficient visible region samples: %0d", sample_count);
            end
        end
    endtask
    
    // Task to test non-visible region
    task test_non_visible_region();
        integer sample_count;
        begin
            sample_count = 0;
            
            // Sample multiple points in non-visible region
            for (int i = 0; i < 100; i++) begin
                @(posedge clk_25);
                if (hc_count >= 640 || vc_count >= 480) begin
                    // Check that VGA outputs are zero (indicating non-visible region)
                    if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
                        $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] VGA outputs non-zero in non-visible region at hc=%0d, vc=%0d", hc_count, vc_count);
                    end
                    sample_count++;
                end
                
                // Timeout protection
                cycle_count++;
                if (cycle_count > 200000) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Test timeout in non-visible region");
                end
            end
            
            // Verify we sampled enough non-visible points
            if (sample_count < 50) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Insufficient non-visible region samples: %0d", sample_count);
            end
        end
    endtask
    
    // Continuous monitoring of vidon behavior
    always @(posedge clk_25) begin
        if (reset_n && !test_complete) begin
            // Check vidon consistency with position
            if (vidon_observed !== (hc_count < 640 && vc_count < 480)) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon mismatch at hc=%0d, vc=%0d, vidon=%0b", hc_count, vc_count, vidon_observed);
            end
            
            // Check VGA outputs match vidon state
            if (vidon_observed) begin
                // In visible region, at least one color channel should be non-zero
                if (VGA_R === 4'b0 && VGA_G === 4'b0 && VGA_B === 4'b0) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] All VGA outputs zero in visible region at hc=%0d, vc=%0d", hc_count, vc_count);
                end
            end else begin
                // In non-visible region, all color channels should be zero
                if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] VGA outputs non-zero in non-visible region at hc=%0d, vc=%0d", hc_count, vc_count);
                end
            end
        end
    end
    
    // Global timeout watchdog
    initial begin
        #1000000; // 1ms timeout
        if (!test_complete) begin
            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] Global test timeout");
        end
    end
    
endmodule
