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
    
    // Task to apply reset
    task apply_reset();
        begin
            reset = 1;
            inPCM = 4'b0000;
            inValid = 0;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            reset = 0;
        end
    endtask
    
    // Task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        begin
            inPredictSamp = pred;
            inStepIndex = step_idx;
            inStateLoad = 1;
            @(posedge clock);
            #1;
            inStateLoad = 0;
        end
    endtask
    
    // Task to send valid input
    task send_input(input [3:0] pcm_data);
        begin
            inPCM = pcm_data;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
        end
    endtask
    
    // Test 1: ready_when_no_predictor
    task test_ready_when_no_predictor();
        begin
            $display("Testing: ready_when_no_predictor");
            
            // Apply reset
            apply_reset();
            
            // After reset, predictor should not be valid, so inReady should be high
            #1;
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not asserted after reset when no predictor is valid");
            end
            
            // Check inReady remains high after a few clock cycles
            repeat (3) begin
                @(posedge clock);
                #1;
                if (inReady !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_INPUT_READY] inReady deasserted when no predictor is valid");
                end
            end
            
            // Load state - predictor still not valid until input processed
            load_state(16'h1000, 7'h10);
            #1;
            
            // inReady should still be high after state load (no input processed yet)
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady deasserted after state load but before input processing");
            end
            
            // Send input to make predictor valid
            send_input(4'b0001);
            #1;
            
            // Now predictor should be valid, inReady should be low
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not deasserted after processing input");
            end
            
            $display("PASS: ready_when_no_predictor");
        end
    endtask
    
    // Test 2: not_ready_when_predictor_valid
    task test_not_ready_when_predictor_valid();
        begin
            $display("Testing: not_ready_when_predictor_valid");
            
            // Apply reset
            apply_reset();
            
            // Load initial state
            load_state(16'h2000, 7'h20);
            #1;
            
            // Send input to make predictor valid
            send_input(4'b0010);
            #1;
            
            // Check inReady is low when predictor is valid (outValid should be high)
            if (outValid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] outValid not asserted after processing input");
            end
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady asserted when predictor is valid");
            end
            
            // Send another input and check inReady is low while outValid is high
            send_input(4'b0101);
            #1;
            if (outValid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] outValid not asserted after second input");
            end
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady asserted when predictor is valid after second input");
            end
            
            // Check inReady is low only while outValid is high (predictor valid)
            // Wait for outValid to deassert, then inReady should return high
            wait (outValid === 1'b0);
            #1;
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not reasserted after predictor becomes invalid");
            end
            
            $display("PASS: not_ready_when_predictor_valid");
        end
    endtask
    
    // Test 3: ready returns after reset clears predictor
    task test_ready_after_reset();
        begin
            $display("Testing: ready_after_reset");
            
            // Apply reset
            apply_reset();
            
            // Load state and process input to make predictor valid
            load_state(16'h3000, 7'h30);
            send_input(4'b0011);
            #1;
            
            // Verify not ready while predictor is valid
            if (outValid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] outValid not asserted after loading state and processing input");
            end
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not low after loading state and processing input");
            end
            
            // Apply reset to clear predictor
            apply_reset();
            #1;
            
            // Verify ready is high again
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not asserted after reset clears predictor");
            end
            
            $display("PASS: ready_after_reset");
        end
    endtask
    
    // Test 4: ready behavior with state load and immediate input
    task test_ready_with_state_load_and_input();
        begin
            $display("Testing: ready_with_state_load_and_input");
            
            // Apply reset
            apply_reset();
            
            // Load state and send input in same cycle
            inPredictSamp = 16'h4000;
            inStepIndex = 7'h40;
            inStateLoad = 1;
            inPCM = 4'b0011;
            inValid = 1;
            @(posedge clock);
            #1;
            inStateLoad = 0;
            inValid = 0;
            
            // After state load and input, predictor should be valid, so inReady should be low
            if (outValid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] outValid not asserted after state load with input");
            end
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not low after state load with input");
            end
            
            // Wait for outValid to deassert, then inReady should return high
            wait (outValid === 1'b0);
            #1;
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not reasserted after predictor becomes invalid");
            end
            
            $display("PASS: ready_with_state_load_and_input");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Wait for initial reset
        #10;
        
        // Run tests
        test_ready_when_no_predictor();
        test_not_ready_when_predictor_valid();
        test_ready_after_reset();
        test_ready_with_state_load_and_input();
        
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
