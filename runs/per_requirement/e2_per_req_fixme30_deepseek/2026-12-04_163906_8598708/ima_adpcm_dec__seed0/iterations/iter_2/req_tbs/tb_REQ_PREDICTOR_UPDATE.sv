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
    localparam int MAX_POS = 32767;
    localparam int MAX_NEG = -32768;

    // Function to get step size from index
    function automatic int get_step_size(input int index);
        case (index)
            0: get_step_size = 7;
            1: get_step_size = 8;
            2: get_step_size = 9;
            3: get_step_size = 10;
            4: get_step_size = 11;
            5: get_step_size = 12;
            6: get_step_size = 13;
            7: get_step_size = 14;
            8: get_step_size = 16;
            9: get_step_size = 17;
            10: get_step_size = 19;
            11: get_step_size = 21;
            12: get_step_size = 23;
            13: get_step_size = 25;
            14: get_step_size = 28;
            15: get_step_size = 31;
            16: get_step_size = 34;
            17: get_step_size = 37;
            18: get_step_size = 41;
            19: get_step_size = 45;
            20: get_step_size = 50;
            21: get_step_size = 55;
            22: get_step_size = 60;
            23: get_step_size = 66;
            24: get_step_size = 73;
            25: get_step_size = 80;
            26: get_step_size = 88;
            27: get_step_size = 97;
            28: get_step_size = 107;
            29: get_step_size = 118;
            30: get_step_size = 130;
            31: get_step_size = 143;
            32: get_step_size = 157;
            33: get_step_size = 173;
            34: get_step_size = 190;
            35: get_step_size = 209;
            36: get_step_size = 230;
            37: get_step_size = 253;
            38: get_step_size = 279;
            39: get_step_size = 307;
            40: get_step_size = 337;
            41: get_step_size = 371;
            42: get_step_size = 408;
            43: get_step_size = 449;
            44: get_step_size = 494;
            45: get_step_size = 544;
            46: get_step_size = 598;
            47: get_step_size = 658;
            48: get_step_size = 724;
            49: get_step_size = 796;
            50: get_step_size = 876;
            51: get_step_size = 963;
            52: get_step_size = 1060;
            53: get_step_size = 1166;
            54: get_step_size = 1282;
            55: get_step_size = 1411;
            56: get_step_size = 1552;
            57: get_step_size = 1707;
            58: get_step_size = 1878;
            59: get_step_size = 2066;
            60: get_step_size = 2272;
            61: get_step_size = 2499;
            62: get_step_size = 2749;
            63: get_step_size = 3024;
            64: get_step_size = 3327;
            65: get_step_size = 3660;
            66: get_step_size = 4026;
            67: get_step_size = 4428;
            68: get_step_size = 4871;
            69: get_step_size = 5358;
            70: get_step_size = 5894;
            71: get_step_size = 6484;
            72: get_step_size = 7132;
            73: get_step_size = 7845;
            74: get_step_size = 8630;
            75: get_step_size = 9493;
            76: get_step_size = 10442;
            77: get_step_size = 11487;
            78: get_step_size = 12635;
            79: get_step_size = 13899;
            80: get_step_size = 15289;
            81: get_step_size = 16818;
            82: get_step_size = 18500;
            83: get_step_size = 20350;
            84: get_step_size = 22385;
            85: get_step_size = 24623;
            86: get_step_size = 27086;
            87: get_step_size = 29794;
            88: get_step_size = 32767;
            default: get_step_size = 7;
        endcase
    endfunction

    // Function to get index adjustment
    function automatic int get_index_adjust(input [3:0] code);
        case (code)
            4'b0000: get_index_adjust = -1;
            4'b0001: get_index_adjust = -1;
            4'b0010: get_index_adjust = -1;
            4'b0011: get_index_adjust = -1;
            4'b0100: get_index_adjust = 2;
            4'b0101: get_index_adjust = 4;
            4'b0110: get_index_adjust = 6;
            4'b0111: get_index_adjust = 8;
            4'b1000: get_index_adjust = -1;
            4'b1001: get_index_adjust = -1;
            4'b1010: get_index_adjust = -1;
            4'b1011: get_index_adjust = -1;
            4'b1100: get_index_adjust = 2;
            4'b1101: get_index_adjust = 4;
            4'b1110: get_index_adjust = 6;
            4'b1111: get_index_adjust = 8;
            default: get_index_adjust = -1;
        endcase
    endfunction

    // Helper function to compute expected predictor
    function automatic int compute_expected_predictor(
        input int predictor,
        input int step_size,
        input [3:0] code
    );
        int diff;
        int new_predictor;
        diff = step_size >> 3;
        if (code[2]) diff += step_size >> 1;
        if (code[1]) diff += step_size >> 2;
        if (code[0]) diff += step_size >> 3;
        
        if (code[3]) begin
            new_predictor = predictor - diff;
        end else begin
            new_predictor = predictor + diff;
        end
        
        if (new_predictor > MAX_POS) new_predictor = MAX_POS;
        else if (new_predictor < MAX_NEG) new_predictor = MAX_NEG;
        
        return new_predictor;
    endfunction

    // Task to apply reset
    task apply_reset;
        begin
            reset = 1;
            inValid = 0;
            inStateLoad = 0;
            inPCM = 4'b0;
            inPredictSamp = 16'b0;
            inStepIndex = 7'b0;
            @(posedge clock);
            #2;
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
            #2;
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
            // Wait for inReady before sending
            @(negedge clock);
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: inReady not asserted before sending", scenario);
            end
            
            inValid = 1;
            inPCM = code;
            @(posedge clock);
            #2;
            inValid = 0;
            
            // Sample outputs after settling
            @(negedge clock);
            if (outValid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outValid not asserted after valid input", scenario);
            end
            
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
        apply_reset;
        
        // ============================================
        // Test 1: valid_input_positive_overflow
        // ============================================
        $display("Testing positive overflow scenario...");
        
        current_predictor = 32760;
        current_step_index = 88;
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        step_size = get_step_size(current_step_index);
        
        expected_predictor = compute_expected_predictor(current_predictor, step_size, 4'b0111);
        
        if (expected_predictor != MAX_POS) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Test setup error: expected overflow not achieved");
        end
        
        send_code_and_check(4'b0111, expected_predictor, "valid_input_positive_overflow");
        
        // ============================================
        // Test 2: valid_input_negative_overflow
        // ============================================
        $display("Testing negative overflow scenario...");
        
        current_predictor = -32760;
        current_step_index = 88;
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        step_size = get_step_size(current_step_index);
        
        expected_predictor = compute_expected_predictor(current_predictor, step_size, 4'b1111);
        
        if (expected_predictor != MAX_NEG) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Test setup error: expected negative overflow not achieved");
        end
        
        send_code_and_check(4'b1111, expected_predictor, "valid_input_negative_overflow");
        
        // ============================================
        // Test 3: valid_input_normal
        // ============================================
        $display("Testing normal (non-overflow) scenario...");
        
        current_predictor = 1000;
        current_step_index = 20;
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        step_size = get_step_size(current_step_index);
        
        expected_predictor = compute_expected_predictor(current_predictor, step_size, 4'b0000);
        
        if (expected_predictor <= MAX_NEG || expected_predictor >= MAX_POS) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Test setup error: unexpected overflow in normal scenario");
        end
        
        send_code_and_check(4'b0000, expected_predictor, "valid_input_normal");
        
        // Test another normal case with negative code
        current_predictor = -500;
        current_step_index = 30;
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        step_size = get_step_size(current_step_index);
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
        current_step_index = 0;
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        step_size = get_step_size(current_step_index);
        expected_predictor = compute_expected_predictor(current_predictor, step_size, 4'b0000);
        
        if (expected_predictor != 32760) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Boundary test: expected 32760, got %0d", expected_predictor);
        end
        
        send_code_and_check(4'b0000, expected_predictor, "boundary_positive_no_overflow");
        
        // Test exact negative boundary (no overflow)
        current_predictor = -32760;
        current_step_index = 0;
        load_state(current_predictor[15:0], current_step_index[6:0]);
        
        step_size = get_step_size(current_step_index);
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
        
        @(negedge clock);
        inValid = 0;
        @(posedge clock);
        #2;
        @(negedge clock);
        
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
        inPCM = 4'b0111;
        inPredictSamp = 16'd500;
        inStepIndex = 7'd15;
        @(posedge clock);
        #2;
        inStateLoad = 0;
        inValid = 0;
        
        step_size = get_step_size(15);
        expected_predictor = compute_expected_predictor(500, step_size, 4'b0000);
        send_code_and_check(4'b0000, expected_predictor, "state_load_priority");
        
        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

endmodule
