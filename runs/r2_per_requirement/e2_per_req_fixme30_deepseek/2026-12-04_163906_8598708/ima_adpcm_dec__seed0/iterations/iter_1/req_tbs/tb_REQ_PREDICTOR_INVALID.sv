module tb_REQ_PREDICTOR_INVALID;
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
    
    // Test task to initialize DUT state
    task initialize_dut();
        begin
            reset = 1;
            inValid = 0;
            inStateLoad = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            #1;
            reset = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Test task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        begin
            inStateLoad = 1;
            inPredictSamp = pred;
            inStepIndex = step_idx;
            @(posedge clock);
            #1;
            inStateLoad = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Test task to process one valid input
    task process_input(input [3:0] pcm_data);
        begin
            inValid = 1;
            inPCM = pcm_data;
            @(posedge clock);
            #1;
            inValid = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0000;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        
        // Wait for reset
        @(posedge clock);
        #1;
        
        // Test 1: After reset, with no valid input, outValid should be 0
        initialize_dut();
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 after reset with no valid input");
        end
        
        // Test 2: Load state, then no valid input - outValid should be 0
        load_state(16'h1000, 7'h10);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 after state load with no valid input");
        end
        
        // Test 3: Process valid input, then no valid input - outValid should be 0
        process_input(4'b0101);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 1 after valid input");
        end
        
        // Now with no valid input, outValid should be 0
        @(posedge clock);
        #1;
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 when no valid input is present");
        end
        
        // Test 4: Multiple cycles with no valid input
        repeat (3) begin
            @(posedge clock);
            #1;
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should remain 0 with no valid input");
            end
        end
        
        // Test 5: After valid input, then no valid input for several cycles
        process_input(4'b1010);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 1 after valid input");
        end
        
        repeat (2) begin
            @(posedge clock);
            #1;
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 with no valid input after processing");
            end
        end
        
        // Test 6: Reset with no valid input
        reset = 1;
        @(posedge clock);
        #1;
        reset = 0;
        @(posedge clock);
        #1;
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 after reset with no valid input");
        end
        
        // Test 7: State load with no valid input
        load_state(16'h2000, 7'h20);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 after state load with no valid input");
        end
        
        // Test 8: No valid input, no reset, no state load - outValid should be 0
        inValid = 0;
        reset = 0;
        inStateLoad = 0;
        repeat (5) begin
            @(posedge clock);
            #1;
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 with no valid input, no reset, no state load");
            end
        end
        
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Testbench timeout");
    end
    
endmodule
