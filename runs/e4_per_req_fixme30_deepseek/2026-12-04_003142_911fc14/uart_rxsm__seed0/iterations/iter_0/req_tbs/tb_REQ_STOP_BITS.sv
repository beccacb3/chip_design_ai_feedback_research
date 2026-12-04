`timescale 1ns/1ps

module tb_REQ_STOP_BITS;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer errors = 0;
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
            RxD = 1;
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to send one clock enable pulse
    task send_ce;
        begin
            @(negedge Clk);
            CE_16x = 1;
            @(negedge Clk);
            CE_16x = 0;
        end
    endtask
    
    // Task to send a complete UART frame
    // data: 7 or 8 bits based on Len
    // parity: 0 for none, 1 for odd, 2 for even, 3 for stick 0, 4 for stick 1
    // stop: 0 for 1 stop bit, 1 for 2 stop bits
    // Returns 1 if frame valid, 0 if error expected
    task send_uart_frame;
        input [7:0] data;
        input parity_mode; // 0=none, 1=odd, 2=even, 3=stick0, 4=stick1
        input stop_bits;   // 0=1 stop, 1=2 stop
        input expect_error; // 1 if expecting error
        output reg frame_valid;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        reg [8:0] expected_rd;
        reg expected_we;
        reg expected_error;
        begin
            // Wait for idle state
            wait(RxIdle);
            
            // Send start bit
            @(negedge Clk);
            RxD = 0;
            send_ce; // Sample start bit
            
            // Send data bits
            data_bits = (Len == 0) ? {1'b0, data[6:0]} : data;
            for (i = 0; i < (Len == 0 ? 7 : 8); i = i + 1) begin
                @(negedge Clk);
                RxD = data_bits[i];
                send_ce;
            end
            
            // Send parity bit if enabled
            if (ParEn) begin
                // Calculate parity
                case (parity_mode)
                    1: parity_bit = ^data_bits[6:0]; // odd
                    2: parity_bit = ~^data_bits[6:0]; // even
                    3: parity_bit = 0; // stick 0
                    4: parity_bit = 1; // stick 1
                    default: parity_bit = 0;
                endcase
                @(negedge Clk);
                RxD = parity_bit;
                send_ce;
            end
            
            // Send stop bits
            if (stop_bits == 0) begin
                // One stop bit
                @(negedge Clk);
                RxD = 1;
                send_ce;
                // Check stop state
                if (!RxStop) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxStop state during stop bit");
                end
                // Check WE_RHR after stop bit
                @(negedge Clk);
                if (expect_error) begin
                    if (WE_RHR) begin
                        $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on error");
                    end
                end else begin
                    if (!WE_RHR) begin
                        $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after valid stop bit");
                    end
                end
            end else begin
                // Two stop bits
                // First stop bit
                @(negedge Clk);
                RxD = 1;
                send_ce;
                // Check first stop state
                if (!RxStop) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxStop state during first stop bit");
                end
                // Second stop bit
                @(negedge Clk);
                RxD = 1;
                send_ce;
                // Check still in stop state
                if (!RxStop) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxStop state during second stop bit");
                end
                // Check WE_RHR after second stop bit
                @(negedge Clk);
                if (expect_error) begin
                    if (WE_RHR) begin
                        $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on error");
                    end
                end else begin
                    if (!WE_RHR) begin
                        $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after valid stop bits");
                    end
                end
            end
            
            // Check error flag
            if (expect_error) begin
                if (!RxError) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] Expected RxError to be asserted");
                end
            end else begin
                if (RxError) begin
                    $fatal(1, "FAIL: [REQ_STOP_BITS] RxError should not be asserted for valid frame");
                end
            end
            
            frame_valid = !expect_error;
        end
    endtask
    
    // Test 1: One stop bit mode with valid stop
    task test_one_stop_valid;
        reg frame_valid;
        begin
            $display("Test: one_stop_mode valid");
            reset_dut;
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            send_uart_frame(8'h55, 0, 0, 0, frame_valid);
            if (!frame_valid) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Valid one-stop frame reported as error");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Two stop bits mode with valid stop
    task test_two_stop_valid;
        reg frame_valid;
        begin
            $display("Test: two_stop_mode valid");
            reset_dut;
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            send_uart_frame(8'hAA, 0, 1, 0, frame_valid);
            if (!frame_valid) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Valid two-stop frame reported as error");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: One stop bit mode with invalid stop (0 instead of 1)
    task test_one_stop_invalid;
        reg frame_valid;
        integer i;
        begin
            $display("Test: one_stop_mode invalid");
            reset_dut;
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            
            // Send frame with invalid stop bit
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // Send invalid stop bit (0)
            @(negedge Clk);
            RxD = 0;
            send_ce;
            
            // Check error
            @(negedge Clk);
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Expected framing error for invalid stop bit");
            end
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on framing error");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: Two stop bits mode with invalid first stop
    task test_two_stop_invalid_first;
        reg frame_valid;
        integer i;
        begin
            $display("Test: two_stop_mode invalid first stop");
            reset_dut;
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            
            // Send frame with invalid first stop bit
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // Send invalid first stop bit (0)
            @(negedge Clk);
            RxD = 0;
            send_ce;
            
            // Check error
            @(negedge Clk);
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Expected framing error for invalid first stop bit");
            end
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on framing error");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Two stop bits mode with invalid second stop
    task test_two_stop_invalid_second;
        reg frame_valid;
        integer i;
        begin
            $display("Test: two_stop_mode invalid second stop");
            reset_dut;
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            
            // Send frame with invalid second stop bit
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // Send first stop bit (valid)
            @(negedge Clk);
            RxD = 1;
            send_ce;
            
            // Send invalid second stop bit (0)
            @(negedge Clk);
            RxD = 0;
            send_ce;
            
            // Check error
            @(negedge Clk);
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Expected framing error for invalid second stop bit");
            end
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on framing error");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: Check state transitions during stop bits
    task test_stop_state_transitions;
        integer i;
        begin
            $display("Test: stop state transitions");
            reset_dut;
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            
            // Send valid frame and check states
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // Send stop bit
            @(negedge Clk);
            RxD = 1;
            send_ce;
            
            // Check we're in stop state
            if (!RxStop) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Not in RxStop state during stop bit");
            end
            
            // Check WE_RHR is asserted
            @(negedge Clk);
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after stop bit");
            end
            
            // Check we return to idle
            @(negedge Clk);
            if (!RxIdle) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Not returned to idle after frame");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: Check first_stop_state and second_stop_state for two stop bits
    task test_two_stop_states;
        integer i;
        begin
            $display("Test: two stop states");
            reset_dut;
            Len = 1;
            NumStop = 1;
            ParEn = 0;
            
            // Send valid frame with two stop bits
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // First stop bit
            @(negedge Clk);
            RxD = 1;
            send_ce;
            if (!RxStop) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Not in RxStop state during first stop bit");
            end
            
            // Second stop bit
            @(negedge Clk);
            RxD = 1;
            send_ce;
            if (!RxStop) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Not in RxStop state during second stop bit");
            end
            
            // Check WE_RHR after second stop
            @(negedge Clk);
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR not asserted after two stop bits");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 8: Check valid_stop with parity enabled
    task test_valid_stop_with_parity;
        reg frame_valid;
        begin
            $display("Test: valid stop with parity");
            reset_dut;
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00; // Odd parity
            
            // Send frame with odd parity
            send_uart_frame(8'h55, 1, 0, 0, frame_valid);
            if (!frame_valid) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Valid frame with parity reported as error");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 9: Check invalid_stop with parity enabled
    task test_invalid_stop_with_parity;
        integer i;
        begin
            $display("Test: invalid stop with parity");
            reset_dut;
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b00; // Odd parity
            
            // Send frame with invalid stop
            wait(RxIdle);
            @(negedge Clk);
            RxD = 0; // Start bit
            send_ce;
            
            // Send data 0x55
            for (i = 0; i < 8; i = i + 1) begin
                @(negedge Clk);
                RxD = (8'h55 >> i) & 1;
                send_ce;
            end
            
            // Send parity bit (odd for 0x55)
            @(negedge Clk);
            RxD = ^8'h55; // Odd parity
            send_ce;
            
            // Send invalid stop bit (0)
            @(negedge Clk);
            RxD = 0;
            send_ce;
            
            // Check error
            @(negedge Clk);
            if (!RxError) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Expected framing error with parity enabled");
            end
            if (WE_RHR) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] WE_RHR should not be asserted on framing error");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 10: Check 7-bit data mode with stop bits
    task test_7bit_data_stop;
        reg frame_valid;
        begin
            $display("Test: 7-bit data with stop bits");
            reset_dut;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            
            // Send 7-bit frame
            send_uart_frame(8'h55, 0, 0, 0, frame_valid);
            if (!frame_valid) begin
                $fatal(1, "FAIL: [REQ_STOP_BITS] Valid 7-bit frame reported as error");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        Len = 1;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Wait for reset
        #(CLK_PERIOD*2);
        Rst = 0;
        #(CLK_PERIOD*2);
        
        // Run all tests
        test_one_stop_valid;
        test_two_stop_valid;
        test_one_stop_invalid;
        test_two_stop_invalid_first;
        test_two_stop_invalid_second;
        test_stop_state_transitions;
        test_two_stop_states;
        test_valid_stop_with_parity;
        test_invalid_stop_with_parity;
        test_7bit_data_stop;
        
        // All tests passed
        $display("PASS: [REQ_STOP_BITS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_STOP_BITS] Simulation timeout");
    end

endmodule
