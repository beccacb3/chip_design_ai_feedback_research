`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT signals
    reg Rst;
    reg Clk;
    reg CE_16x;
    reg Len;
    reg NumStop;
    reg ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR;
    wire RxWait;
    wire RxIdle;
    wire RxStart;
    wire RxShift;
    wire RxParity;
    wire RxStop;
    wire RxError;
    
    // DUT instantiation
    UART_RXSM dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE_16x(CE_16x),
        .Len(Len),
        .NumStop(NumStop),
        .ParEn(ParEn),
        .Par(Par),
        .RxD(RxD),
        .RD(RD),
        .WE_RHR(WE_RHR),
        .RxWait(RxWait),
        .RxIdle(RxIdle),
        .RxStart(RxStart),
        .RxShift(RxShift),
        .RxParity(RxParity),
        .RxStop(RxStop),
        .RxError(RxError)
    );
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // Task to check reset state
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Check data and control outputs
            if (RD !== 9'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - RD not zero after reset, got %0h", test_name, RD);
            end
            if (WE_RHR !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - WE_RHR not zero after reset, got %0b", test_name, WE_RHR);
            end
            // Check status signals - RxWait should be high (waiting for start bit)
            if (RxWait !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - RxWait not high after reset, got %0b", test_name, RxWait);
            end
            // RxIdle may or may not be high - check that at least one of RxWait/RxIdle is active
            if (RxWait !== 1'b1 && RxIdle !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - Neither RxWait nor RxIdle high after reset", test_name);
            end
            // Other state signals should be low
            if (RxStart !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - RxStart not zero after reset, got %0b", test_name, RxStart);
            end
            if (RxShift !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - RxShift not zero after reset, got %0b", test_name, RxShift);
            end
            if (RxParity !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - RxParity not zero after reset, got %0b", test_name, RxParity);
            end
            if (RxStop !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - RxStop not zero after reset, got %0b", test_name, RxStop);
            end
            if (RxError !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %0s - RxError not zero after reset, got %0b", test_name, RxError);
            end
        end
    endtask
    
    // Task to apply reset with proper settling time
    task apply_reset;
        begin
            Rst = 1'b1;
            #(CLK_PERIOD * 2);  // Allow multiple clock edges for reset to propagate
            Rst = 1'b0;
            #(CLK_PERIOD * 2);  // Allow state to settle after release
        end
    endtask
    
    // Task to initialize inputs
    task init_inputs;
        begin
            CE_16x = 1'b0;
            Len = 1'b0;
            NumStop = 1'b0;
            ParEn = 1'b0;
            Par = 2'b00;
            RxD = 1'b1; // Idle high
        end
    endtask
    
    // Test 1: Reset asserted
    task test_reset_asserted;
        begin
            init_inputs();
            Rst = 1'b1;
            #(CLK_PERIOD * 2);
            check_reset_state("reset_asserted");
            
            // Keep reset asserted for multiple cycles
            #(CLK_PERIOD * 2);
            check_reset_state("reset_asserted_multi_cycle");
            
            Rst = 1'b0;
            #(CLK_PERIOD * 2);
        end
    endtask
    
    // Test 2: Reset released - verify state remains reset
    task test_reset_released;
        begin
            check_reset_state("reset_released");
            
            // Apply some clock cycles with no activity
            #(CLK_PERIOD * 2);
            check_reset_state("reset_released_after_cycles");
            
            // Try to start a reception with CE_16x
            CE_16x = 1'b1;
            #(CLK_PERIOD);
            CE_16x = 1'b0;
            #(CLK_PERIOD * 2);
            
            // Should still be in reset state (no start bit detected)
            check_reset_state("reset_released_no_start");
        end
    endtask
    
    // Test 3: Reset during operation
    task test_reset_during_operation;
        begin
            // Start a reception sequence
            CE_16x = 1'b1;
            RxD = 1'b0; // Start bit
            #(CLK_PERIOD);
            CE_16x = 1'b0;
            #(CLK_PERIOD * 2);
            
            // Assert reset during reception
            Rst = 1'b1;
            #(CLK_PERIOD * 2);
            
            // Check reset state
            check_reset_state("reset_during_operation");
            
            // Release reset
            Rst = 1'b0;
            #(CLK_PERIOD * 2);
            check_reset_state("reset_released_after_operation");
        end
    endtask
    
    // Test 4: Reset with different configurations
    task test_reset_configurations;
        begin
            // Test with different configurations
            Len = 1'b1;
            NumStop = 1'b1;
            ParEn = 1'b1;
            Par = 2'b01;
            
            // Apply reset
            Rst = 1'b1;
            #(CLK_PERIOD * 2);
            check_reset_state("reset_with_config");
            
            Rst = 1'b0;
            #(CLK_PERIOD * 2);
            check_reset_state("reset_released_with_config");
            
            // Try different parity settings
            Par = 2'b10;
            #(CLK_PERIOD * 2);
            check_reset_state("reset_with_stick_parity");
            
            // Reset again
            Rst = 1'b1;
            #(CLK_PERIOD * 2);
            check_reset_state("reset_again_with_stick_parity");
            Rst = 1'b0;
            #(CLK_PERIOD * 2);
        end
    endtask
    
    // Test 5: Reset clears any pending data
    task test_reset_clears_data;
        begin
            // Simulate a complete reception
            init_inputs();
            Rst = 1'b0;
            #(CLK_PERIOD * 2);
            
            // Send start bit
            CE_16x = 1'b1;
            RxD = 1'b0;
            #(CLK_PERIOD);
            CE_16x = 1'b0;
            #(CLK_PERIOD * 2);
            
            // Send some data bits
            RxD = 1'b1;
            #(CLK_PERIOD * 2);
            RxD = 1'b0;
            #(CLK_PERIOD * 2);
            
            // Assert reset
            Rst = 1'b1;
            #(CLK_PERIOD * 2);
            
            // Check that data is cleared
            check_reset_state("reset_clears_data");
            
            // Release reset
            Rst = 1'b0;
            #(CLK_PERIOD * 2);
            check_reset_state("reset_released_after_data");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Rst = 0;
        
        // Run tests
        test_reset_asserted();
        test_reset_released();
        test_reset_during_operation();
        test_reset_configurations();
        test_reset_clears_data();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RESET] Simulation timeout");
    end

endmodule
