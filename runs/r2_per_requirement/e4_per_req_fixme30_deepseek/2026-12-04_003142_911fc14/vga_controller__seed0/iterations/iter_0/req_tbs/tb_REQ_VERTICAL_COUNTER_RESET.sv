module tb_REQ_VERTICAL_COUNTER_RESET;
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
    
    // Testbench variables
    logic [10:0] expected_vc;
    logic expected_vs;
    
    // Task to check reset behavior
    task check_reset_behavior;
        input logic [10:0] expected_vc_value;
        input logic expected_vs_value;
        begin
            // Sample after clock edge to avoid races
            @(negedge clk_50);
            #1;
            
            // Check vertical counter reset
            if (dut.vc !== expected_vc_value) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] Vertical counter not reset to 0. Expected: %0d, Actual: %0d", 
                       expected_vc_value, dut.vc);
            end
            
            // Check VGA_VS deasserted
            if (VGA_VS !== expected_vs_value) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted. Expected: %0d, Actual: %0d", 
                       expected_vs_value, VGA_VS);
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
        
        // Wait for initial reset to take effect
        @(negedge clk_50);
        #1;
        
        // Check reset behavior
        $display("Checking reset behavior...");
        check_reset_behavior(11'b0, 1'b1);
        
        // Test with reset held low for multiple cycles
        repeat (5) @(negedge clk_50);
        #1;
        
        // Verify counter remains at 0 during reset
        if (dut.vc !== 11'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] Vertical counter changed during reset. Actual: %0d", dut.vc);
        end
        
        // Verify VGA_VS remains deasserted during reset
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS changed during reset. Actual: %0d", VGA_VS);
        end
        
        // Test with different SW values during reset
        SW = 9'b101010101;
        pixel = 3'b101;
        read_data = 3'b010;
        
        repeat (3) @(negedge clk_50);
        #1;
        
        // Verify counter still at 0
        if (dut.vc !== 11'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] Vertical counter not 0 with different inputs. Actual: %0d", dut.vc);
        end
        
        // Verify VGA_VS still deasserted
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted with different inputs. Actual: %0d", VGA_VS);
        end
        
        // Test reset deassertion
        reset_n = 1;
        @(negedge clk_50);
        #1;
        
        // After reset deassertion, counter should start counting from 0
        if (dut.vc !== 11'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] Vertical counter not 0 after reset deassertion. Actual: %0d", dut.vc);
        end
        
        // Verify VGA_VS remains deasserted after reset
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted after reset deassertion. Actual: %0d", VGA_VS);
        end
        
        // Test reset re-assertion after counter has advanced
        // Let counter advance for a few cycles
        repeat (10) @(negedge clk_50);
        #1;
        
        // Re-assert reset
        reset_n = 0;
        @(negedge clk_50);
        #1;
        
        // Verify counter reset to 0
        if (dut.vc !== 11'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] Vertical counter not reset to 0 after re-assertion. Actual: %0d", dut.vc);
        end
        
        // Verify VGA_VS deasserted
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted after re-assertion. Actual: %0d", VGA_VS);
        end
        
        // All checks passed
        $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] Test timeout");
    end
    
endmodule
