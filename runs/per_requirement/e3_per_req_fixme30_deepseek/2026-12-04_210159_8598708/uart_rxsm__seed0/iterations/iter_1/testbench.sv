`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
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
    
    // Task to check reset state after proper settling
    task check_reset_state;
        input [31:0] test_id;
        begin
            // Wait for negedge to ensure outputs have settled
            @(negedge Clk);
            #1;
            
            // Check RD is zero
            if (RD !== 9'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RD not reset to 0, got %09b", test_id, RD); end
            end
            
            // Check WE_RHR is zero
            if (WE_RHR !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: WE_RHR not reset to 0, got %b", test_id, WE_RHR); end
            end
            
            // Check status signals
            if (RxWait !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxWait not 1 after reset, got %b", test_id, RxWait); end
            end
            
            if (RxIdle !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxIdle not 1 after reset, got %b", test_id, RxIdle); end
            end
            
            if (RxStart !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxStart not 0 after reset, got %b", test_id, RxStart); end
            end
            
            if (RxShift !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxShift not 0 after reset, got %b", test_id, RxShift); end
            end
            
            if (RxParity !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxParity not 0 after reset, got %b", test_id, RxParity); end
            end
            
            if (RxStop !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxStop not 0 after reset, got %b", test_id, RxStop); end
            end
            
            if (RxError !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxError not 0 after reset, got %b", test_id, RxError); end
            end
        end
    endtask
    
    // Task to apply reset and wait for settling
    task apply_reset;
        input [31:0] test_id;
        begin
            Rst = 1;
            // Hold reset for multiple clock cycles
            repeat (3) @(posedge Clk);
            check_reset_state(test_id);
        end
    endtask
    
    // Task to release reset and verify idle state
    task release_reset;
        input [31:0] test_id;
        begin
            Rst = 0;
            // Wait for negedge to ensure outputs settle
            @(negedge Clk);
            #1;
            
            if (RxWait !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxWait not 1 after reset release, got %b", test_id, RxWait); end
            end
            
            if (RxIdle !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RxIdle not 1 after reset release, got %b", test_id, RxIdle); end
            end
            
            if (RD !== 9'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: RD not 0 after reset release, got %09b", test_id, RD); end
            end
            
            if (WE_RHR !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test %0d: WE_RHR not 0 after reset release, got %b", test_id, WE_RHR); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        Rst = 1;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Test 1: Reset asserted (initial)
        apply_reset(1);
        
        // Test 2: Reset released
        release_reset(2);
        
        // Test 3: Reset during operation
        // Start a reception sequence
        CE_16x = 1;
        RxD = 0; // Start bit condition
        
        // Wait for potential state change
        repeat (5) @(posedge Clk);
        
        // Assert reset during operation
        apply_reset(3);
        
        // Test 4: Reset with different configurations
        Len = 1;
        NumStop = 1;
        ParEn = 1;
        Par = 2'b01;
        RxD = 0;
        
        apply_reset(4);
        
        // Test 5: Reset release with different configs
        release_reset(5);
        
        // Test 6: Multiple reset cycles
        repeat (3) begin
            apply_reset(6);
            release_reset(6);
        end
        
        // Test 7: Reset with CE_16x active
        CE_16x = 1;
        apply_reset(7);
        
        // Test 8: Reset with RxD low (potential start bit)
        RxD = 0;
        apply_reset(8);
        
        // Test 9: Verify reset overrides any state
        // Try to get into a non-idle state first
        Rst = 0;
        CE_16x = 1;
        RxD = 0; // Start bit condition
        
        // Wait for potential state change
        repeat (5) @(posedge Clk);
        
        // Now apply reset
        apply_reset(9);
        
        // Test 10: Reset while WE_RHR might be high
        // Simulate a complete reception first
        Rst = 0;
        CE_16x = 1;
        Len = 0; // 7 bits
        NumStop = 0; // 1 stop bit
        ParEn = 0; // No parity
        RxD = 1;
        
        // Send start bit
        @(posedge Clk);
        RxD = 0;
        repeat (16) @(posedge Clk);
        
        // Send 7 data bits (0x55 = 1010101)
        RxD = 1; // bit 0
        repeat (16) @(posedge Clk);
        RxD = 0; // bit 1
        repeat (16) @(posedge Clk);
        RxD = 1; // bit 2
        repeat (16) @(posedge Clk);
        RxD = 0; // bit 3
        repeat (16) @(posedge Clk);
        RxD = 1; // bit 4
        repeat (16) @(posedge Clk);
        RxD = 0; // bit 5
        repeat (16) @(posedge Clk);
        RxD = 1; // bit 6
        repeat (16) @(posedge Clk);
        
        // Stop bit
        RxD = 1;
        repeat (16) @(posedge Clk);
        
        // Check if WE_RHR was asserted
        @(negedge Clk);
        #1;
        if (WE_RHR !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Test 10: WE_RHR not asserted after reception, got %b", WE_RHR); end
        end
        
        // Now apply reset
        apply_reset(10);
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RECEIVE_TIMING =====
module tb_REQ_RECEIVE_TIMING;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer errors = 0;
    integer test_count = 0;
    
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
    
    // Clock generation (100MHz)
    always #5 Clk = ~Clk;
    
    // Task to reset DUT
    task reset_dut;
        begin
            Rst = 1;
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for idle state
    task wait_idle;
        begin
            wait(RxIdle == 1);
            #1;
        end
    endtask
    
    // Task to send one CE_16x pulse
    task send_ce;
        begin
            @(posedge Clk);
            #1;
            CE_16x = 1;
            @(posedge Clk);
            #1;
            CE_16x = 0;
        end
    endtask
    
    // Task to send a complete UART frame
    task send_frame;
        input [7:0] data;
        input parity_en;
        input [1:0] parity_type;
        input stop_bits;
        input data_len;
        integer i;
        reg parity_bit;
        reg [7:0] temp_data;
        begin
            // Start bit
            RxD = 0;
            send_ce();
            
            // Data bits (LSB first)
            temp_data = data;
            for (i = 0; i < (data_len ? 8 : 7); i = i + 1) begin
                RxD = temp_data[i];
                send_ce();
            end
            
            // Parity bit if enabled
            if (parity_en) begin
                // Calculate parity
                parity_bit = ^temp_data[6:0]; // XOR of data bits
                if (data_len) parity_bit = ^temp_data[7:0];
                
                // Adjust for parity type
                case (parity_type)
                    2'b00: parity_bit = ~parity_bit; // odd
                    2'b01: parity_bit = parity_bit;  // even
                    2'b10: parity_bit = 0;           // stick 0
                    2'b11: parity_bit = 1;           // stick 1
                endcase
                RxD = parity_bit;
                send_ce();
            end
            
            // Stop bits
            RxD = 1;
            send_ce();
            if (stop_bits) send_ce();
        end
    endtask
    
    // Test 1: Sampling enabled - verify FSM advances with CE_16x
    task test_sampling_enabled;
        begin
            $display("Test: sampling_enabled");
            reset_dut();
            wait_idle();
            
            // Start a frame with CE_16x enabled
            RxD = 0;
            send_ce();
            #1;
            
            // Check that we left idle state
            if (RxIdle !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave idle after start bit with CE_16x"); end
            end
            if (RxStart !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart not asserted after start bit detection"); end
            end
            
            // Continue with data bits
            RxD = 1; // First data bit
            send_ce();
            #1;
            
            // Check we're in shift state
            if (RxShift !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not in shift state after data bit with CE_16x"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Sampling disabled - verify FSM does not advance without CE_16x
    task test_sampling_disabled;
        begin
            $display("Test: sampling_disabled");
            reset_dut();
            wait_idle();
            
            // Try to start frame without CE_16x
            RxD = 0;
            @(posedge Clk);
            #1;
            
            // FSM should remain idle
            if (RxIdle !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x"); end
            end
            
            // Now enable CE_16x and verify start
            send_ce();
            #1;
            if (RxStart !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not start with CE_16x enabled"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: Terminal count - verify bit counter reaches terminal count
    task test_terminal_count;
        begin
            $display("Test: terminal_count");
            reset_dut();
            wait_idle();
            
            // Send complete 7-bit frame with no parity, 1 stop bit
            send_frame(8'h55, 0, 2'b00, 0, 0);
            #1;
            
            // Check WE_RHR asserted (frame complete)
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after complete frame"); end
            end
            
            // Check received data
            if (RD[7:0] !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect received data: expected 0x55, got 0x%02x", RD[7:0]); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: FSM enabled - verify FSM transitions through all states
    task test_fsm_enabled;
        begin
            $display("Test: fsm_enabled");
            reset_dut();
            wait_idle();
            
            // Send 8-bit frame with even parity, 2 stop bits
            send_frame(8'hA5, 1, 2'b01, 1, 1);
            #1;
            
            // Check WE_RHR asserted
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for 8-bit frame with parity"); end
            end
            
            // Check received data
            if (RD[7:0] !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect received data: expected 0xA5, got 0x%02x", RD[7:0]); end
            end
            
            // Check error bit not set
            if (RD[8] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set for valid frame"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Verify FSM stays in state without CE_16x
    task test_fsm_stays;
        reg start_state;
        begin
            $display("Test: fsm_stays");
            reset_dut();
            wait_idle();
            
            // Start frame
            RxD = 0;
            send_ce();
            #1;
            
            // Record state
            start_state = RxStart;
            
            // Wait several clocks without CE_16x
            repeat (5) @(posedge Clk);
            #1;
            
            // State should not change
            if (RxStart !== start_state) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM state changed without CE_16x"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: Verify bit counter increments with CE_16x
    task test_bit_counter;
        begin
            $display("Test: bit_counter");
            reset_dut();
            wait_idle();
            
            // Start frame and send multiple data bits
            RxD = 0;
            send_ce();
            #1;
            
            // Send 8 data bits
            RxD = 1;
            repeat (8) send_ce();
            #1;
            
            // Should be in parity or stop state
            if (RxShift !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not past shift state after 8 data bits"); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 0;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Run tests
        test_sampling_enabled();
        test_sampling_disabled();
        test_terminal_count();
        test_fsm_enabled();
        test_fsm_stays();
        test_bit_counter();
        
        // All tests passed
        $display("PASS: [REQ_RECEIVE_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Simulation timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_DATA_RECEPTION =====
module tb_REQ_DATA_RECEPTION;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, CE_16x, Len, NumStop, ParEn;
    logic [1:0] Par;
    logic RxD;
    logic [8:0] RD;
    logic WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer errors = 0;
    logic [7:0] tx_data;
    logic [8:0] expected_RD;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    localparam BITS_PER_FRAME = 16; // 16x oversampling
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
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
    
    // Task to send a single bit with proper timing
    task send_bit(input logic bit_val);
        integer i;
        begin
            RxD = bit_val;
            for (i = 0; i < BITS_PER_FRAME; i++) begin
                @(posedge Clk);
                #1;
            end
        end
    endtask
    
    // Task to send a UART frame
    task send_frame(input [7:0] data, input logic len_bit, input logic [1:0] parity_type, input logic parity_en);
        integer i;
        logic parity_bit;
        logic [7:0] data_bits;
        begin
            // Start bit
            send_bit(0);
            
            // Data bits
            data_bits = data;
            for (i = 0; i < (len_bit ? 8 : 7); i++) begin
                send_bit(data_bits[i]);
            end
            
            // Parity bit if enabled
            if (parity_en) begin
                // Calculate parity
                parity_bit = ^data_bits[6:0];
                if (len_bit) parity_bit = parity_bit ^ data_bits[7];
                
                // Apply parity type
                case (parity_type)
                    2'b00: parity_bit = ~parity_bit; // Odd
                    2'b01: parity_bit = parity_bit;  // Even
                    2'b10: parity_bit = 1;           // Stick high
                    2'b11: parity_bit = 0;           // Stick low
                endcase
                
                send_bit(parity_bit);
            end
            
            // Stop bit(s)
            send_bit(1);
            if (NumStop) begin
                send_bit(1);
            end
        end
    endtask
    
    // Task to wait for WE_RHR assertion
    task wait_for_we_rhr();
        integer timeout;
        begin
            timeout = 0;
            while (!WE_RHR && timeout < 200) begin
                @(posedge Clk);
                #1;
                timeout++;
            end
            if (timeout >= 200) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for WE_RHR"); end
            end
        end
    endtask
    
    // Task to reset DUT
    task reset_dut();
        begin
            Rst = 1;
            RxD = 1;
            CE_16x = 1;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            @(posedge Clk);
            #1;
            Rst = 0;
            // Wait for DUT to enter idle state
            repeat (5) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check received data
    task check_data(input [8:0] expected, input string test_name);
        begin
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: Expected RD=%h, got %h", test_name, expected, RD); end
            end
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: WE_RHR not asserted", test_name); end
            end
        end
    endtask
    
    // Initial stimulus
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 1;
        RxD = 1;
        CE_16x = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Reset DUT
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD);
        
        // Test 1: length_zero - 7-bit data reception
        reset_dut();
        Len = 0;
        ParEn = 0;
        NumStop = 0;
        tx_data = 8'b01010101; // 7-bit data: 1010101
        expected_RD = {1'b0, tx_data[6:0]}; // Error bit = 0, data = 7 bits
        send_frame(tx_data, 0, 2'b00, 0);
        wait_for_we_rhr();
        check_data(expected_RD, "length_zero");
        
        // Test 2: length_one - 8-bit data reception
        reset_dut();
        Len = 1;
        ParEn = 0;
        NumStop = 0;
        tx_data = 8'b11001100;
        expected_RD = {1'b0, tx_data}; // Error bit = 0, data = 8 bits
        send_frame(tx_data, 1, 2'b00, 0);
        wait_for_we_rhr();
        check_data(expected_RD, "length_one");
        
        // Test 3: receive_zero - all zeros
        reset_dut();
        Len = 1;
        ParEn = 0;
        NumStop = 0;
        tx_data = 8'b00000000;
        expected_RD = {1'b0, tx_data};
        send_frame(tx_data, 1, 2'b00, 0);
        wait_for_we_rhr();
        check_data(expected_RD, "receive_zero");
        
        // Test 4: receive_one - all ones
        reset_dut();
        Len = 1;
        ParEn = 0;
        NumStop = 0;
        tx_data = 8'b11111111;
        expected_RD = {1'b0, tx_data};
        send_frame(tx_data, 1, 2'b00, 0);
        wait_for_we_rhr();
        check_data(expected_RD, "receive_one");
        
        // Test 5: last_bit_seven - 7-bit mode with last bit = 1
        reset_dut();
        Len = 0;
        ParEn = 0;
        NumStop = 0;
        tx_data = 8'b10000001; // 7-bit data: 0000001
        expected_RD = {1'b0, tx_data[6:0]};
        send_frame(tx_data, 0, 2'b00, 0);
        wait_for_we_rhr();
        check_data(expected_RD, "last_bit_seven");
        
        // Test 6: last_bit_eight - 8-bit mode with last bit = 1
        reset_dut();
        Len = 1;
        ParEn = 0;
        NumStop = 0;
        tx_data = 8'b10000001;
        expected_RD = {1'b0, tx_data};
        send_frame(tx_data, 1, 2'b00, 0);
        wait_for_we_rhr();
        check_data(expected_RD, "last_bit_eight");
        
        // Additional test: 7-bit mode with all ones
        reset_dut();
        Len = 0;
        ParEn = 0;
        NumStop = 0;
        tx_data = 8'b11111111; // 7-bit data: 1111111
        expected_RD = {1'b0, tx_data[6:0]};
        send_frame(tx_data, 0, 2'b00, 0);
        wait_for_we_rhr();
        check_data(expected_RD, "seven_bit_all_ones");
        
        // Additional test: 8-bit mode with alternating pattern
        reset_dut();
        Len = 1;
        ParEn = 0;
        NumStop = 0;
        tx_data = 8'b10101010;
        expected_RD = {1'b0, tx_data};
        send_frame(tx_data, 1, 2'b00, 0);
        wait_for_we_rhr();
        check_data(expected_RD, "eight_bit_alternating");
        
        // Test with two stop bits
        reset_dut();
        Len = 1;
        ParEn = 0;
        NumStop = 1;
        tx_data = 8'b01010101;
        expected_RD = {1'b0, tx_data};
        send_frame(tx_data, 1, 2'b00, 0);
        wait_for_we_rhr();
        check_data(expected_RD, "two_stop_bits");
        
        // Test with parity enabled (even parity)
        reset_dut();
        Len = 1;
        ParEn = 1;
        NumStop = 0;
        Par = 2'b01; // Even parity
        tx_data = 8'b01010101; // 4 ones, even parity = 0
        expected_RD = {1'b0, tx_data};
        send_frame(tx_data, 1, 2'b01, 1);
        wait_for_we_rhr();
        check_data(expected_RD, "even_parity");
        
        // Test with parity enabled (odd parity)
        reset_dut();
        Len = 1;
        ParEn = 1;
        NumStop = 0;
        Par = 2'b00; // Odd parity
        tx_data = 8'b01010101; // 4 ones, odd parity = 1
        expected_RD = {1'b0, tx_data};
        send_frame(tx_data, 1, 2'b00, 1);
        wait_for_we_rhr();
        check_data(expected_RD, "odd_parity");
        
        // Test with stick parity high
        reset_dut();
        Len = 1;
        ParEn = 1;
        NumStop = 0;
        Par = 2'b10; // Stick high
        tx_data = 8'b01010101;
        expected_RD = {1'b0, tx_data};
        send_frame(tx_data, 1, 2'b10, 1);
        wait_for_we_rhr();
        check_data(expected_RD, "stick_parity_high");
        
        // Test with stick parity low
        reset_dut();
        Len = 1;
        ParEn = 1;
        NumStop = 0;
        Par = 2'b11; // Stick low
        tx_data = 8'b01010101;
        expected_RD = {1'b0, tx_data};
        send_frame(tx_data, 1, 2'b11, 1);
        wait_for_we_rhr();
        check_data(expected_RD, "stick_parity_low");
        
        // Test 7-bit with parity
        reset_dut();
        Len = 0;
        ParEn = 1;
        NumStop = 0;
        Par = 2'b01; // Even parity
        tx_data = 8'b01010101; // 7-bit data: 1010101 (4 ones), even parity = 0
        expected_RD = {1'b0, tx_data[6:0]};
        send_frame(tx_data, 0, 2'b01, 1);
        wait_for_we_rhr();
        check_data(expected_RD, "seven_bit_even_parity");
        
        $display("PASS: [REQ_DATA_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_PARITY =====
module tb_REQ_PARITY;
    reg __req_done = 1'b0;
  // DUT signals
  logic Rst, Clk, CE_16x, Len, NumStop, ParEn;
  logic [1:0] Par;
  logic RxD;
  logic [8:0] RD;
  logic WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  
  // Testbench control
  int error_count = 0;
  logic [7:0] tx_data;
  logic tx_parity;
  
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
    .RxParity(RxParity),
    .RxStop(RxStop),
    .RxError(RxError)
  );
  
  // Clock generation
  initial begin
    Clk = 0;
    forever #5 Clk = ~Clk;
  end
  
  // Task to reset DUT
  task reset_dut();
    begin
      Rst = 1;
      CE_16x = 0;
      RxD = 1;
      Len = 1; // 8 bits default
      NumStop = 0; // 1 stop bit
      ParEn = 0;
      Par = 2'b00;
      @(posedge Clk);
      #1;
      Rst = 0;
      @(posedge Clk);
      #1;
    end
  endtask
  
  // Task to send a UART frame
  task send_frame(
    input [7:0] data,
    input parity_en,
    input [1:0] parity_type,
    input stop_bits,
    input data_len,
    input corrupt_parity,
    input corrupt_stop
  );
    int i;
    logic parity_bit;
    logic [7:0] actual_data;
    int num_data_bits;
    int num_stops;
    begin
      // Configure DUT
      ParEn = parity_en;
      Par = parity_type;
      NumStop = stop_bits;
      Len = data_len;
      
      // Calculate number of data bits
      num_data_bits = data_len ? 8 : 7;
      actual_data = data & (data_len ? 8'hFF : 8'h7F);
      
      // Calculate expected parity
      if (parity_en) begin
        case (parity_type)
          2'b00: parity_bit = ^actual_data; // odd
          2'b01: parity_bit = ~^actual_data; // even
          2'b10: parity_bit = 0; // stick 0
          2'b11: parity_bit = 1; // stick 1
        endcase
        if (corrupt_parity) parity_bit = ~parity_bit;
      end
      
      // Start bit
      @(posedge Clk);
      #1;
      RxD = 0;
      CE_16x = 1;
      
      // Wait for start bit detection (16 cycles)
      repeat (16) @(posedge Clk);
      #1;
      
      // Send data bits (LSB first)
      for (i = 0; i < num_data_bits; i++) begin
        RxD = actual_data[i];
        repeat (16) @(posedge Clk);
        #1;
      end
      
      // Send parity bit if enabled
      if (parity_en) begin
        RxD = parity_bit;
        repeat (16) @(posedge Clk);
        #1;
      end
      
      // Send stop bits
      num_stops = stop_bits ? 2 : 1;
      for (i = 0; i < num_stops; i++) begin
        if (corrupt_stop && i == 0)
          RxD = 0; // Corrupt first stop bit
        else
          RxD = 1;
        repeat (16) @(posedge Clk);
        #1;
      end
      
      // End of frame
      CE_16x = 0;
      RxD = 1;
    end
  endtask
  
  // Task to wait for WE_RHR assertion and check data
  task check_data(
    input [7:0] expected_data,
    input expected_error,
    input [1:0] test_id
  );
    int wait_count;
    begin
      wait_count = 0;
      // Wait for WE_RHR to assert (up to 50 cycles)
      while (WE_RHR !== 1 && wait_count < 50) begin
        @(posedge Clk);
        #1;
        wait_count++;
      end
      
      if (WE_RHR !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Test %0d: WE_RHR not asserted", test_id); end
      end
      if (RD[7:0] !== expected_data) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Test %0d: Data mismatch. Expected %02h, got %02h", 
               test_id, expected_data, RD[7:0]); end
      end
      if (RD[8] !== expected_error) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Test %0d: Error bit mismatch. Expected %0b, got %0b",
               test_id, expected_error, RD[8]); end
      end
    end
  endtask
  
  // Task to wait for RxError assertion and check error state
  task check_error(
    input [1:0] test_id
  );
    int wait_count;
    begin
      wait_count = 0;
      // Wait for RxError to assert (up to 50 cycles)
      while (RxError !== 1 && wait_count < 50) begin
        @(posedge Clk);
        #1;
        wait_count++;
      end
      
      if (RxError !== 1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Test %0d: RxError not asserted", test_id); end
      end
      if (WE_RHR !== 0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PARITY] Test %0d: WE_RHR should be 0 on error", test_id); end
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize
    reset_dut();
    
    // Test 1: Parity disabled
    begin
      send_frame(8'hA5, 0, 2'b00, 0, 1, 0, 0);
      check_data(8'hA5, 0, 1);
      reset_dut();
    end
    
    // Test 2: Odd parity, no error
    begin
      send_frame(8'hA5, 1, 2'b00, 0, 1, 0, 0);
      check_data(8'hA5, 0, 2);
      reset_dut();
    end
    
    // Test 3: Even parity, no error
    begin
      send_frame(8'hA5, 1, 2'b01, 0, 1, 0, 0);
      check_data(8'hA5, 0, 3);
      reset_dut();
    end
    
    // Test 4: Stick parity 0, no error
    begin
      send_frame(8'hA5, 1, 2'b10, 0, 1, 0, 0);
      check_data(8'hA5, 0, 4);
      reset_dut();
    end
    
    // Test 5: Stick parity 1, no error
    begin
      send_frame(8'hA5, 1, 2'b11, 0, 1, 0, 0);
      check_data(8'hA5, 0, 5);
      reset_dut();
    end
    
    // Test 6: Odd parity error
    begin
      send_frame(8'hA5, 1, 2'b00, 0, 1, 1, 0);
      check_error(6);
      reset_dut();
    end
    
    // Test 7: Even parity error
    begin
      send_frame(8'hA5, 1, 2'b01, 0, 1, 1, 0);
      check_error(7);
      reset_dut();
    end
    
    // Test 8: Stick parity 0 error
    begin
      send_frame(8'hA5, 1, 2'b10, 0, 1, 1, 0);
      check_error(8);
      reset_dut();
    end
    
    // Test 9: Stick parity 1 error
    begin
      send_frame(8'hA5, 1, 2'b11, 0, 1, 1, 0);
      check_error(9);
      reset_dut();
    end
    
    // Test 10: 7-bit data with parity
    begin
      send_frame(8'h25, 1, 2'b00, 0, 0, 0, 0);
      check_data(8'h25, 0, 10);
      reset_dut();
    end
    
    // Test 11: 7-bit data with parity error
    begin
      send_frame(8'h25, 1, 2'b01, 0, 0, 1, 0);
      check_error(11);
      reset_dut();
    end
    
    // Test 12: Two stop bits with parity
    begin
      send_frame(8'hA5, 1, 2'b00, 1, 1, 0, 0);
      check_data(8'hA5, 0, 12);
      reset_dut();
    end
    
    // Test 13: Parity disabled with framing error
    begin
      send_frame(8'hA5, 0, 2'b00, 0, 1, 0, 1);
      check_error(13);
      reset_dut();
    end
    
    // Test 14: Parity error with framing error
    begin
      send_frame(8'hA5, 1, 2'b00, 0, 1, 1, 1);
      check_error(14);
      reset_dut();
    end
    
    // Test 15: All zeros with even parity
    begin
      send_frame(8'h00, 1, 2'b01, 0, 1, 0, 0);
      check_data(8'h00, 0, 15);
      reset_dut();
    end
    
    // Test 16: All ones with odd parity
    begin
      send_frame(8'hFF, 1, 2'b00, 0, 1, 0, 0);
      check_data(8'hFF, 0, 16);
      reset_dut();
    end
    
    // Test 17: 7-bit all ones with stick parity 0
    begin
      send_frame(8'h7F, 1, 2'b10, 0, 0, 0, 0);
      check_data(8'h7F, 0, 17);
      reset_dut();
    end
    
    // Test 18: 7-bit all zeros with stick parity 1
    begin
      send_frame(8'h00, 1, 2'b11, 0, 0, 0, 0);
      check_data(8'h00, 0, 18);
      reset_dut();
    end
    
    // Test 19: Two stop bits with parity error
    begin
      send_frame(8'hA5, 1, 2'b00, 1, 1, 1, 0);
      check_error(19);
      reset_dut();
    end
    
    // Test 20: Two stop bits with framing error
    begin
      send_frame(8'hA5, 1, 2'b00, 1, 1, 0, 1);
      check_error(20);
      reset_dut();
    end
    
    $display("PASS: [REQ_PARITY]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
endmodule

// ===== Requirement Group: REQ_ERROR_RECOVERY =====
module tb_REQ_ERROR_RECOVERY;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_num = 0;
    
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
    
    // Clock generation - 100MHz
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset
    task apply_reset;
        begin
            Rst = 1;
            CE_16x = 0;
            RxD = 1;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to send a UART frame with specific data and parity
    // Returns 1 if error expected, 0 if no error
    task send_uart_frame;
        input [7:0] data;
        input [1:0] parity_type;
        input parity_enable;
        input data_len; // 0=7bit, 1=8bit
        input stop_bits; // 0=1 stop, 1=2 stop
        input force_parity_error;
        input force_frame_error;
        output reg error_detected;
        integer i;
        reg [7:0] tx_data;
        reg [7:0] parity_data;
        reg parity_bit;
        reg [1:0] stop_count;
        begin
            error_detected = 0;
            tx_data = data;
            
            // Configure DUT
            Len = data_len;
            NumStop = stop_bits;
            ParEn = parity_enable;
            Par = parity_type;
            
            // Wait for idle state
            @(posedge Clk);
            #1;
            if (!RxIdle) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] DUT not in idle state before frame"); end
            end
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Check start bit detected
            if (!RxStart) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Start bit not detected"); end
            end
            
            // Send data bits
            for (i = 0; i < (data_len ? 8 : 7); i = i + 1) begin
                RxD = tx_data[i];
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Check shift state
            if (!RxShift) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in shift state during data reception"); end
            end
            
            // Send parity bit if enabled
            if (parity_enable) begin
                // Calculate parity using fixed-width operations
                parity_data = data_len ? tx_data : (tx_data & 8'h7F);
                
                if (parity_type == 2'b00) begin // Odd
                    parity_bit = ^parity_data ^ 1'b1;
                end else if (parity_type == 2'b01) begin // Even
                    parity_bit = ^parity_data;
                end else if (parity_type == 2'b10) begin // Stick 0
                    parity_bit = 0;
                end else begin // Stick 1
                    parity_bit = 1;
                end
                
                if (force_parity_error) begin
                    parity_bit = ~parity_bit;
                end
                
                RxD = parity_bit;
                repeat(16) @(posedge Clk);
                #1;
                
                // Check parity state
                if (!RxParity) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in parity state during parity reception"); end
                end
            end
            
            // Send stop bits
            stop_count = stop_bits ? 2 : 1;
            for (i = 0; i < stop_count; i = i + 1) begin
                if (force_frame_error && i == 0) begin
                    RxD = 0; // Force frame error
                end else begin
                    RxD = 1;
                end
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Check for error
            #1;
            if (force_parity_error || force_frame_error) begin
                if (!RxError) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Error not detected for forced error"); end
                end
                error_detected = 1;
            end else begin
                if (RxError) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Unexpected error detected"); end
                end
            end
            
            // Wait for recovery to idle
            repeat(20) @(posedge Clk);
            #1;
            
            // Check recovery to idle/wait state
            if (!RxIdle && !RxWait) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] DUT did not recover to idle/wait state after error"); end
            end
        end
    endtask
    
    // Test 1: Parity error with 8-bit data, even parity, 1 stop bit
    task test_parity_error_8bit_even;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Parity error with 8-bit data, even parity", test_num);
            send_uart_frame(8'hA5, 2'b01, 1, 1, 0, 1, 0, error_detected);
            if (!error_detected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Parity error not detected in test %0d", test_num); end
            end
        end
    endtask
    
    // Test 2: Parity error with 7-bit data, odd parity, 2 stop bits
    task test_parity_error_7bit_odd;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Parity error with 7-bit data, odd parity", test_num);
            send_uart_frame(8'h55, 2'b00, 1, 0, 1, 1, 0, error_detected);
            if (!error_detected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Parity error not detected in test %0d", test_num); end
            end
        end
    endtask
    
    // Test 3: Frame error with 8-bit data, no parity, 1 stop bit
    task test_frame_error_8bit;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Frame error with 8-bit data, no parity", test_num);
            send_uart_frame(8'h3C, 2'b00, 0, 1, 0, 0, 1, error_detected);
            if (!error_detected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Frame error not detected in test %0d", test_num); end
            end
        end
    endtask
    
    // Test 4: Frame error with 7-bit data, no parity, 2 stop bits
    task test_frame_error_7bit;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Frame error with 7-bit data, no parity", test_num);
            send_uart_frame(8'h2D, 2'b00, 0, 0, 1, 0, 1, error_detected);
            if (!error_detected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Frame error not detected in test %0d", test_num); end
            end
        end
    endtask
    
    // Test 5: Stick parity 0 error
    task test_stick0_parity_error;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Stick 0 parity error", test_num);
            send_uart_frame(8'hA5, 2'b10, 1, 1, 0, 1, 0, error_detected);
            if (!error_detected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Stick 0 parity error not detected in test %0d", test_num); end
            end
        end
    endtask
    
    // Test 6: Stick 1 parity error
    task test_stick1_parity_error;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Stick 1 parity error", test_num);
            send_uart_frame(8'h5A, 2'b11, 1, 1, 0, 1, 0, error_detected);
            if (!error_detected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Stick 1 parity error not detected in test %0d", test_num); end
            end
        end
    endtask
    
    // Test 7: Recovery after error - send valid frame after error
    task test_recovery_after_error;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Recovery after error - valid frame follows", test_num);
            
            // Send frame with parity error
            send_uart_frame(8'hA5, 2'b01, 1, 1, 0, 1, 0, error_detected);
            if (!error_detected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Parity error not detected in test %0d", test_num); end
            end
            
            // Send valid frame
            send_uart_frame(8'h5A, 2'b01, 1, 1, 0, 0, 0, error_detected);
            if (error_detected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Valid frame after error incorrectly flagged in test %0d", test_num); end
            end
            
            // Check WE_RHR was asserted for valid frame
            if (!WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR not asserted for valid frame after error in test %0d", test_num); end
            end
        end
    endtask
    
    // Test 8: Error output state check
    task test_error_output;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Error output state check", test_num);
            
            // Send frame with frame error
            send_uart_frame(8'hA5, 2'b00, 0, 1, 0, 0, 1, error_detected);
            if (!error_detected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Frame error not detected in test %0d", test_num); end
            end
            
            // Check error state signals
            if (!RxError) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted in error state in test %0d", test_num); end
            end
            
            // Check that WE_RHR is not asserted during error
            if (WE_RHR) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] WE_RHR incorrectly asserted during error in test %0d", test_num); end
            end
        end
    endtask
    
    // Test 9: Waiting state after error
    task test_waiting_state;
        reg error_detected;
        begin
            test_num = test_num + 1;
            $display("Test %0d: Waiting state after error", test_num);
            
            // Send frame with parity error
            send_uart_frame(8'hA5, 2'b01, 1, 1, 0, 1, 0, error_detected);
            if (!error_detected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Parity error not detected in test %0d", test_num); end
            end
            
            // Check waiting state
            if (!RxWait && !RxIdle) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] Not in waiting/idle state after error in test %0d", test_num); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        CE_16x = 0;
        RxD = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Apply reset
        apply_reset;
        
        // Run tests
        test_parity_error_8bit_even;
        test_parity_error_7bit_odd;
        test_frame_error_8bit;
        test_frame_error_7bit;
        test_stick0_parity_error;
        test_stick1_parity_error;
        test_recovery_after_error;
        test_error_output;
        test_waiting_state;
        
        // All tests passed
        $display("PASS: [REQ_ERROR_RECOVERY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_RECEIVE_OUTPUT =====
module tb_REQ_RECEIVE_OUTPUT;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR;
    wire RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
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
    
    // Task to reset DUT
    task reset_dut;
        begin
            Rst = 1;
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
            CE_16x = 1;
        end
    endtask
    
    // Task to send a UART frame
    // data: 7 or 8 bits data
    // parity_mode: 0=none, 1=odd, 2=even, 3=stick0, 4=stick1
    // stop_bits: 1 or 2
    // len_sel: 0=7bits, 1=8bits
    // par_sel: parity type selection
    // par_en: parity enable
    task send_frame;
        input [7:0] data;
        input [3:0] parity_mode;
        input [1:0] stop_bits;
        input [1:0] len_sel;
        input [1:0] par_sel;
        input par_en;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        begin
            // Configure DUT
            Len = len_sel[0];
            NumStop = stop_bits[0];
            ParEn = par_en;
            Par = par_sel;
            
            // Determine data bits to send
            data_bits = (len_sel[0] == 0) ? {1'b0, data[6:0]} : data;
            
            // Calculate parity
            case (parity_mode)
                0: parity_bit = 0; // no parity
                1: parity_bit = ^data_bits; // odd
                2: parity_bit = ~^data_bits; // even
                3: parity_bit = 0; // stick 0
                4: parity_bit = 1; // stick 1
                default: parity_bit = 0;
            endcase
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send data bits (LSB first)
            for (i = 0; i < (len_sel[0] ? 8 : 7); i++) begin
                RxD = data_bits[i];
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send parity bit if enabled
            if (par_en) begin
                RxD = parity_bit;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bits
            RxD = 1;
            repeat(16 * stop_bits) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for WE_RHR assertion with timeout
    task wait_for_we_rhr;
        input [127:0] test_name;
        integer timeout_count;
        begin
            timeout_count = 0;
            while (WE_RHR !== 1) begin
                @(posedge Clk);
                #1;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] %0s: Timeout waiting for WE_RHR", test_name); end
                end
            end
        end
    endtask
    
    // Task to check output after WE_RHR is asserted
    task check_output;
        input [8:0] expected_RD;
        input [127:0] test_name;
        begin
            test_count = test_count + 1;
            wait_for_we_rhr(test_name);
            #1;
            if (RD !== expected_RD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] %0s: RD mismatch. Expected %h, got %h", 
                       test_name, expected_RD, RD); end
            end
            if (WE_RHR !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] %0s: WE_RHR should be high", test_name); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Test 1: output_enabled - basic reception with output
        reset_dut;
        send_frame(8'h55, 0, 1, 1, 2'b00, 0); // 8 bits, no parity, 1 stop
        check_output({1'b0, 8'h55}, "output_enabled_basic");
        
        // Test 2: output_disabled - check WE_RHR is 0 when not receiving
        reset_dut;
        #100;
        if (WE_RHR !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] output_disabled_idle: WE_RHR should be 0 in idle"); end
        end
        if (RD !== 9'h000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] output_disabled_idle: RD should be 0 in idle"); end
        end
        
        // Test 3: valid_output_zero - data of all zeros
        reset_dut;
        send_frame(8'h00, 0, 1, 1, 2'b00, 0);
        check_output({1'b0, 8'h00}, "valid_output_zero");
        
        // Test 4: valid_output_nonzero - data of all ones
        reset_dut;
        send_frame(8'hFF, 0, 1, 1, 2'b00, 0);
        check_output({1'b0, 8'hFF}, "valid_output_nonzero");
        
        // Test 5: error_output_enabled - parity error should set error bit
        reset_dut;
        // Send frame with wrong parity (even parity expected, send odd)
        send_frame(8'h55, 1, 1, 1, 2'b01, 1); // even parity expected, send odd
        check_output({1'b1, 8'h55}, "error_output_parity");
        
        // Test 6: 7-bit data with output
        reset_dut;
        send_frame(8'h2A, 0, 1, 0, 2'b00, 0); // 7 bits
        check_output({1'b0, 8'h2A}, "output_7bit_data");
        
        // Test 7: Two stop bits with output
        reset_dut;
        send_frame(8'hA5, 0, 2, 1, 2'b00, 0); // 2 stop bits
        check_output({1'b0, 8'hA5}, "output_two_stop_bits");
        
        // Test 8: Stick parity 0 with output
        reset_dut;
        send_frame(8'h33, 3, 1, 1, 2'b10, 1); // stick 0 parity
        check_output({1'b0, 8'h33}, "output_stick0_parity");
        
        // Test 9: Stick parity 1 with output
        reset_dut;
        send_frame(8'hCC, 4, 1, 1, 2'b11, 1); // stick 1 parity
        check_output({1'b0, 8'hCC}, "output_stick1_parity");
        
        // Test 10: Framing error should set error bit
        reset_dut;
        // Send frame with wrong stop bit (0 instead of 1)
        send_frame(8'h55, 0, 1, 1, 2'b00, 0);
        // Override stop bit to 0
        RxD = 0;
        repeat(16) @(posedge Clk);
        #1;
        check_output({1'b1, 8'h55}, "error_output_framing");
        
        // Test 11: Check WE_RHR pulse duration
        reset_dut;
        send_frame(8'h12, 0, 1, 1, 2'b00, 0);
        wait_for_we_rhr("WE_RHR_pulse");
        #1;
        if (WE_RHR !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR_pulse: WE_RHR should be high after reception"); end
        end
        #20;
        if (WE_RHR !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR_pulse: WE_RHR should be low after one clock"); end
        end
        
        // Test 12: Check RD holds value after WE_RHR goes low
        reset_dut;
        send_frame(8'h78, 0, 1, 1, 2'b00, 0);
        wait_for_we_rhr("RD_hold");
        #1;
        if (RD !== {1'b0, 8'h78}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD_hold: RD should hold value"); end
        end
        #30;
        if (RD !== {1'b0, 8'h78}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD_hold: RD should maintain value after WE_RHR goes low"); end
        end
        
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module uart_rxsm_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_RECEIVE_TIMING u_REQ_RECEIVE_TIMING();
    tb_REQ_DATA_RECEPTION u_REQ_DATA_RECEPTION();
    tb_REQ_PARITY u_REQ_PARITY();
    tb_REQ_ERROR_RECOVERY u_REQ_ERROR_RECOVERY();
    tb_REQ_RECEIVE_OUTPUT u_REQ_RECEIVE_OUTPUT();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_RECEIVE_TIMING.__req_done && u_REQ_DATA_RECEPTION.__req_done && u_REQ_PARITY.__req_done && u_REQ_ERROR_RECOVERY.__req_done && u_REQ_RECEIVE_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
