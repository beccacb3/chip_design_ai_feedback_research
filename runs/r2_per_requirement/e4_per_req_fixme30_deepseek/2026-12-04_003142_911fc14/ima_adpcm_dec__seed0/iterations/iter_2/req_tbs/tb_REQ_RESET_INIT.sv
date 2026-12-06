module tb_REQ_RESET_INIT;
    // DUT signals
    logic clock;
    logic reset;
    logic [3:0] inPCM;
    logic inValid;
    logic inReady;
    logic [15:0] inPredictSamp;
    logic [6:0] inStepIndex;
    logic inStateLoad;
    logic [15:0] outSamp;
    logic outValid;
    
    // DUT instantiation
    ima_adpcm_dec dut (
        .clock(clock),
        .reset(reset),
        .inPCM(inPCM),
        .inValid(inValid),
        .inReady(inReady),
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .outSamp(outSamp),
        .outValid(outValid)
    );
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
    // Task to wait for inReady
    task wait_for_ready;
        int i;
        begin
            i = 0;
            while (i < 100) begin
                @(posedge clock);
                #1;
                if (inReady) begin
                    i = 100;
                end else begin
                    i = i + 1;
                end
            end
            if (!inReady) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] inReady never asserted");
            end
        end
    endtask
    
    // Task to send a valid input and wait for output
    task send_input(input [3:0] code);
        int i;
        begin
            // Wait for ready
            wait_for_ready();
            
            // Drive input
            inValid = 1;
            inPCM = code;
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Wait for output valid
            i = 0;
            while (i < 100) begin
                @(posedge clock);
                #1;
                if (outValid) begin
                    i = 100;
                end else begin
                    i = i + 1;
                end
            end
            if (!outValid) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] outValid never asserted after input");
            end
        end
    endtask
    
    // Test task
    task check_reset_asserted;
        begin
            // Initialize inputs
            inPCM = 4'b0000;
            inValid = 0;
            inPredictSamp = 16'h1234;
            inStepIndex = 7'b0101010;
            inStateLoad = 0;
            
            // Assert reset
            reset = 1;
            @(posedge clock);
            #1; // Wait for outputs to settle
            
            // Check all reset conditions
            if (outSamp !== 16'h0000)
                $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared to zero during reset");
            if (outValid !== 0)
                $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted during reset");
            
            // Deassert reset
            reset = 0;
            @(posedge clock);
            #1;
            
            // After reset deassertion, outValid should still be 0
            if (outValid !== 0)
                $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after reset deassertion");
            
            // Check that inReady is asserted after reset
            if (!inReady)
                $fatal(1, "FAIL: [REQ_RESET_INIT] inReady not asserted after reset");
            
            // Send code 0 and verify output is 0 (predictor=0, stepIndex=0)
            send_input(4'b0000);
            
            // For code 0 with stepIndex 0, stepSize=7
            // dequant = (2*0+1)*7/4 = 7/4 = 1 (integer division)
            // predictor = 0 + 1 = 1
            // Expected output = 1
            if (outSamp !== 16'h0001)
                $fatal(1, "FAIL: [REQ_RESET_INIT] output not based on reset state (expected 1, got %0d)", outSamp);
            
            // Test with non-zero input to verify stepIndex was reset
            // Load a non-zero state first
            inStateLoad = 1;
            inPredictSamp = 16'h1000;
            inStepIndex = 7'b0001000;
            @(posedge clock);
            #1;
            inStateLoad = 0;
            
            // Now reset again
            reset = 1;
            @(posedge clock);
            #1;
            reset = 0;
            @(posedge clock);
            #1;
            
            // Check inReady after second reset
            if (!inReady)
                $fatal(1, "FAIL: [REQ_RESET_INIT] inReady not asserted after second reset");
            
            // Send a non-zero code
            send_input(4'b0100); // Code 4
            
            // With stepIndex=0, stepSize=7 (from IMA table)
            // For code 4 (0100), sign=0, magnitude=4
            // dequant = (2*4+1)*7/4 = 9*7/4 = 15 (integer division)
            // predictor = 0 + 15 = 15
            if (outSamp !== 16'h000F)
                $fatal(1, "FAIL: [REQ_RESET_INIT] stepIndex not reset to zero (expected output 15, got %0d)", outSamp);
            
            $display("PASS: [REQ_RESET_INIT]");
            $finish;
        end
    endtask
    
    initial begin
        check_reset_asserted;
    end
    
endmodule
