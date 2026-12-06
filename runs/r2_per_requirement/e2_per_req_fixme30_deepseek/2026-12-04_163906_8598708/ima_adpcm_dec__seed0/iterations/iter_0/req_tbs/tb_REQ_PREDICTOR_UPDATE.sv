`timescale 1ns/1ps

module tb_REQ_PREDICTOR_UPDATE;

    // DUT interface signals
    reg clock;
    reg reset;
    reg [3:0] inPCM;
    reg inValid;
    wire inReady;
    reg [15:0] inPredictSamp;
    reg [6:0] inStepIndex;
    reg inStateLoad;
    wire [15:0] outSamp;
    wire outValid;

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

    // Testbench local constants
    localparam int MAX_POS = 32767;  // 16-bit signed max
    localparam int MAX_NEG = -32768; // 16-bit signed min

    // IMA ADPCM step size table (standard IMA table)
    localparam int STEP_TABLE[0:88] = '{
        7, 8, 9, 10, 11, 12, 13, 14, 16, 17,
        19, 21, 23, 25, 28, 31, 34, 37, 41, 45,
        50, 55, 60, 66, 73, 80, 88, 97, 107, 118,
        130, 143, 157, 173, 190, 209, 230, 253, 279, 307,
        337, 371, 408, 449, 494, 544, 598, 658, 724, 796,
        876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066,
        2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358,
        5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899,
        15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767
    };

    // Index adjustment table (standard IMA table)
    localparam int INDEX_TABLE[0:15] = '{
        -1, -1, -1, -1, 2, 4, 6, 8,
        -1, -1, -1, -1, 2, 4, 6, 8
    };

    // Helper function to compute expected predictor
    function automatic int compute_expected_predictor(
        input int predictor,
        input int step_size,
        input [3:0] code
    );
        int diff;
        int new_predictor;
        // Dequantization
        diff = step_size >> 3;
        if (code[2]) diff += step_size >> 1;
        if (code[1]) diff += step_size >> 2;
        if (code[0]) diff += step_size >> 3;
        
        // Apply sign
        if (code[3]) begin
            new_predictor = predictor - diff;
        end else begin
            new_predictor = predictor + diff;
        end
        
        // Saturation
        if (new_predictor > MAX_POS) new_predictor = MAX_POS;
        else if (new_predictor < MAX_NEG) new_predictor = MAX_NEG;
        
        return new_predictor;
    endfunction

    // Task to apply reset
    task apply_reset();
        begin
            reset = 1;
            inValid = 0;
            inStateLoad = 0;
            inPCM = 4'b0;
            inPredictSamp = 16'b0;
            inStepIndex = 7'b0;
            @(posedge clock);
            #1;
            reset = 0;
        end
    endtask

    // Task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        begin
            @(negedge clock);
            inStateLoad = 1;
            inPredictSamp = pred;
            inStepIndex = step_idx;
            inValid = 0;
            @(posedge clock);
            #1;
            inStateLoad = 0;
        end
    endtask

    // Task to send one ADPCM code and check output
    task send_code_and_check(
        input [3:0] code,
        input int expected_predictor,
        input string scenario
    );
        begin
            @(negedge clock);
            inValid = 1;
            inPCM = code;
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Check output valid
            if (outValid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outValid not asserted after valid input", scenario);
            end
            
            // Check output sample matches expected predictor
            if (outSamp !== expected_predictor[15:0]) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outSamp = %0d, expected %0d", 
                       scenario, outSamp, expected_predictor);
            end
        end
    endtask

    // Main test sequence
    initial begin
        int step_size;
        int current_predictor;
        int expected_predictor;
        int current_step_index;
        
        // Initialize signals
        reset = 0;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        
        // Apply reset
        apply_reset();
        
        // ============================================
        // Test 1: valid_input_positive_overflow
        // ============================================
        $display("Testing positive overflow scenario...");
        
        // Load state near maximum positive value
        current_predictor = 32760;
        current_step_index = 88;  // Maximum step size
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        // Get step size
        step_size = STEP_TABLE[current_step_index];
        
        // Send code that will cause positive overflow (code 7 = +diff)
        // With max step size, diff = step_size >> 3 + step_size >> 2 + step_size >> 1
        // = 4095 + 8191 + 16383 = 28669
        // 32760 + 28669 = 61429 > 32767, so overflow
        expected_predictor = compute_expected_predictor(current_predictor, step_size, 4'b0111);
        
        // Verify overflow occurred
        if (expected_predictor != MAX_POS) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Test setup error: expected overflow not achieved");
        end
        
        send_code_and_check(4'b0111, expected_predictor, "valid_input_positive_overflow");
        
        // ============================================
        // Test 2: valid_input_negative_overflow
        // ============================================
        $display("Testing negative overflow scenario...");
        
        // Load state near minimum negative value
        current_predictor = -32760;
        current_step_index = 88;  // Maximum step size
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        // Get step size
        step_size = STEP_TABLE[current_step_index];
        
        // Send code that will cause negative overflow (code 15 = -diff)
        // -32760 - 28669 = -61429 < -32768, so overflow
        expected_predictor = compute_expected_predictor(current_predictor, step_size, 4'b1111);
        
        // Verify overflow occurred
        if (expected_predictor != MAX_NEG) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Test setup error: expected negative overflow not achieved");
        end
        
        send_code_and_check(4'b1111, expected_predictor, "valid_input_negative_overflow");
        
        // ============================================
        // Test 3: valid_input_normal
        // ============================================
        $display("Testing normal (non-overflow) scenario...");
        
        // Load state with moderate values
        current_predictor = 1000;
        current_step_index = 20;
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        // Get step size
        step_size = STEP_TABLE[current_step_index];
        
        // Send code that will not cause overflow (code 0 = +small diff)
        // diff = step_size >> 3 = 23 >> 3 = 2
        // 1000 + 2 = 1002, no overflow
        expected_predictor = compute_expected_predictor(current_predictor, step_size, 4'b0000);
        
        // Verify no overflow occurred
        if (expected_predictor <= MAX_NEG || expected_predictor >= MAX_POS) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Test setup error: unexpected overflow in normal scenario");
        end
        
        send_code_and_check(4'b0000, expected_predictor, "valid_input_normal");
        
        // Test another normal case with negative code
        current_predictor = -500;
        current_step_index = 30;
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        step_size = STEP_TABLE[current_step_index];
        expected_predictor = compute_expected_predictor(current_predictor, step_size, 4'b1000);
        
        if (expected_predictor <= MAX_NEG || expected_predictor >= MAX_POS) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Test setup error: unexpected overflow in normal scenario 2");
        end
        
        send_code_and_check(4'b1000, expected_predictor, "valid_input_normal_negative");
        
        // ============================================
        // Test boundary conditions
        // ============================================
        $display("Testing boundary conditions...");
        
        // Test exact positive boundary (no overflow)
        current_predictor = 32760;
        current_step_index = 0;  // Smallest step size
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        step_size = STEP_TABLE[current_step_index];
        // code 0: diff = 7 >> 3 = 0, so 32760 + 0 = 32760 (no overflow)
        expected_predictor = compute_expected_predictor(current_predictor, step_size, 4'b0000);
        
        if (expected_predictor != 32760) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Boundary test: expected 32760, got %0d", expected_predictor);
        end
        
        send_code_and_check(4'b0000, expected_predictor, "boundary_positive_no_overflow");
        
        // Test exact negative boundary (no overflow)
        current_predictor = -32760;
        current_step_index = 0;
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        step_size = STEP_TABLE[current_step_index];
        // code 8: diff = 0, so -32760 - 0 = -32760 (no overflow)
        expected_predictor = compute_expected_predictor(current_predictor, step_size, 4'b1000);
        
        if (expected_predictor != -32760) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Boundary test: expected -32760, got %0d", expected_predictor);
        end
        
        send_code_and_check(4'b1000, expected_predictor, "boundary_negative_no_overflow");
        
        // ============================================
        // Test that inValid=0 does not update predictor
        // ============================================
        $display("Testing no update when inValid=0...");
        
        current_predictor = 100;
        current_step_index = 10;
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        // Wait a cycle with inValid=0
        @(negedge clock);
        inValid = 0;
        @(posedge clock);
        #1;
        
        // Check that outValid is not asserted
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid asserted when inValid=0");
        end
        
        // ============================================
        // Test that inStateLoad takes priority over inValid
        // ============================================
        $display("Testing inStateLoad priority...");
        
        @(negedge clock);
        inStateLoad = 1;
        inValid = 1;
        inPCM = 4'b0111;  // Would cause overflow if processed
        inPredictSamp = 16'd500;
        inStepIndex = 7'd15;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        inValid = 0;
        
        // After state load, predictor should be 500, not updated by inPCM
        // Send a valid code and check it uses the loaded state
        step_size = STEP_TABLE[15];
        expected_predictor = compute_expected_predictor(500, step_size, 4'b0000);
        send_code_and_check(4'b0000, expected_predictor, "state_load_priority");
        
        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

endmodule
