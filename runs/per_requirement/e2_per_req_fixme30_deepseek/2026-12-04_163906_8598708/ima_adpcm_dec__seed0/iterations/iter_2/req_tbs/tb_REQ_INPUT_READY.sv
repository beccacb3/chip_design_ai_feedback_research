module tb_REQ_INPUT_READY;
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
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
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
    
    // Task to wait for clock edge with small delay to avoid races
    task wait_clk_edge;
        @(posedge clock);
        #1;
    endtask
    
    // Task to reset DUT
    task reset_dut;
        reset = 1;
        inPCM = 4'b0;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0;
        inStateLoad = 0;
        wait_clk_edge();
        reset = 0;
        wait_clk_edge();
    endtask
    
    // Test: ready_when_no_predictor
    task test_ready_when_no_predictor;
        // After reset, no predictor should be valid, so inReady should be high
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not asserted after reset when no predictor is valid");
        end
        
        // Also check after state load is deasserted and no valid input
        inStateLoad = 0;
        inValid = 0;
        wait_clk_edge();
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not asserted when no predictor is valid");
        end
    endtask
    
    // Test: not_ready_when_predictor_valid
    task test_not_ready_when_predictor_valid;
        // Load initial state (this should not make predictor valid)
        inStateLoad = 1;
        inPredictSamp = 16'h1234;
        inStepIndex = 7'b0100000;
        wait_clk_edge();
        inStateLoad = 0;
        wait_clk_edge();
        
        // After state load, predictor should still not be valid, so inReady should be high
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not asserted after state load when no input processed");
        end
        
        // Process a valid input to make predictor valid
        inValid = 1;
        inPCM = 4'b0101;
        wait_clk_edge();
        
        // After input accepted, predictor should be valid, so inReady should be low
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not deasserted when predictor is valid");
        end
        
        // Deassert input valid
        inValid = 0;
        wait_clk_edge();
        
        // Wait for output generation and predictor consumption
        wait_clk_edge();
        
        // After processing, predictor should be consumed, so inReady should be high again
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not reasserted after predictor consumed");
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0;
        inStateLoad = 0;
        
        // Wait for initial clock edge
        wait_clk_edge();
        
        // Reset the DUT
        reset_dut();
        
        // Test 1: ready_when_no_predictor
        test_ready_when_no_predictor();
        
        // Test 2: not_ready_when_predictor_valid
        test_not_ready_when_predictor_valid();
        
        // All tests passed
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_INPUT_READY] Testbench timeout");
    end

endmodule
