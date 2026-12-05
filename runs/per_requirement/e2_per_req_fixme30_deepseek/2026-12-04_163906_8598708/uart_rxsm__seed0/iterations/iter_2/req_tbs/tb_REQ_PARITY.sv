`timescale 1ns/1ps

module tb_REQ_PARITY;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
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
            RxD = 1;
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
            // Wait for idle state
            wait(RxIdle == 1);
            @(negedge Clk);
        end
    endtask
    
    // Task to send one UART frame
    task send_frame;
        input [7:0] data;
        input parity_en;
        input [1:0] parity_type;
        input stop_bits;
        input data_len;
        input corrupt_parity;
        input corrupt_stop;
        integer i;
        reg parity_bit;
        reg [7:0] temp_data;
        reg [7:0] parity_data;
        begin
            // Configure DUT
            ParEn = parity_en;
            Par = parity_type;
            NumStop = (stop_bits == 2) ? 1 : 0;
            Len = (data_len == 8) ? 1 : 0;
            
            // Wait for idle
            @(negedge Clk);
            // Enable CE_16x and wait one clock cycle before start bit
            CE_16x = 1;
            @(negedge Clk);
            
            // Start bit
            RxD = 0;
            repeat(16) @(negedge Clk);
            
            // Data bits (LSB first)
            temp_data = data;
            for (i = 0; i < data_len; i = i + 1) begin
                RxD = temp_data[i];
                repeat(16) @(negedge Clk);
            end
            
            // Parity bit if enabled
            if (parity_en) begin
                // Calculate expected parity using full 8-bit data
                // For 7-bit mode, MSB is 0 (data passed as 8'hXX with bit7=0)
                parity_data = data;
                case (parity_type)
                    2'b00: parity_bit = ^parity_data; // odd
                    2'b01: parity_bit = ~(^parity_data); // even
                    2'b10: parity_bit = 0; // stick 0
                    2'b11: parity_bit = 1; // stick 1
                endcase
                if (corrupt_parity) parity_bit = ~parity_bit;
                RxD = parity_bit;
                repeat(16) @(negedge Clk);
            end
            
            // Stop bits
            RxD = 1;
            repeat(16) @(negedge Clk);
            if (stop_bits == 2) begin
                if (corrupt_stop) RxD = 0;
                repeat(16) @(negedge Clk);
            end
            
            // Return to idle
            RxD = 1;
            CE_16x = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to check WE_RHR and RD
    task check_receive;
        input [7:0] expected_data;
        input expected_error;
        input [7:0] data_len;
        integer timeout_count;
        begin
            // Wait for WE_RHR with timeout
            timeout_count = 0;
            while (WE_RHR !== 1) begin
                @(negedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 1000) begin
                    $fatal(1, "FAIL: [REQ_PARITY] Timeout waiting for WE_RHR");
                end
            end
            @(negedge Clk);
            
            // Check data
            if (data_len == 8) begin
                if (RD[7:0] !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_PARITY] Data mismatch: expected %02h, got %02h", expected_data, RD[7:0]);
                end
            end else begin
                if (RD[6:0] !== expected_data[6:0]) begin
                    $fatal(1, "FAIL: [REQ_PARITY] Data mismatch (7-bit): expected %02h, got %02h", expected_data[6:0], RD[6:0]);
                end
            end
            
            // Check error bit
            if (RD[8] !== expected_error) begin
                $fatal(1, "FAIL: [REQ_PARITY] Error bit mismatch: expected %0b, got %0b", expected_error, RD[8]);
            end
            
            // Check RxError output
            if (RxError !== expected_error) begin
                $fatal(1, "FAIL: [REQ_PARITY] RxError mismatch: expected %0b, got %0b", expected_error, RxError);
            end
            
            // Wait for WE_RHR to deassert
            timeout_count = 0;
            while (WE_RHR !== 0) begin
                @(negedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 1000) begin
                    $fatal(1, "FAIL: [REQ_PARITY] Timeout waiting for WE_RHR deassert");
                end
            end
            @(negedge Clk);
        end
    endtask
    
    // Test 1: Parity disabled
    task test_parity_disabled;
        begin
            $display("Test: parity_disabled");
            reset_dut();
            send_frame(8'hA5, 0, 2'b00, 1, 8, 0, 0);
            check_receive(8'hA5, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Odd parity mode
    task test_odd_mode;
        begin
            $display("Test: odd_mode");
            reset_dut();
            // Data with odd number of 1s (0x55 = 01010101, 4 ones)
            send_frame(8'h55, 1, 2'b00, 1, 8, 0, 0);
            check_receive(8'h55, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: Even parity mode
    task test_even_mode;
        begin
            $display("Test: even_mode");
            reset_dut();
            // Data with even number of 1s (0xAA = 10101010, 4 ones)
            send_frame(8'hAA, 1, 2'b01, 1, 8, 0, 0);
            check_receive(8'hAA, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: Stick parity mode 0
    task test_stick_mode_zero;
        begin
            $display("Test: stick_mode_zero");
            reset_dut();
            // Any data, parity bit should be 0
            send_frame(8'h3C, 1, 2'b10, 1, 8, 0, 0);
            check_receive(8'h3C, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Stick parity mode 1
    task test_stick_mode_one;
        begin
            $display("Test: stick_mode_one");
            reset_dut();
            // Any data, parity bit should be 1
            send_frame(8'hC3, 1, 2'b11, 1, 8, 0, 0);
            check_receive(8'hC3, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: Parity error detection
    task test_parity_error;
        begin
            $display("Test: parity_error");
            reset_dut();
            // Force parity error in odd mode
            send_frame(8'h55, 1, 2'b00, 1, 8, 1, 0);
            check_receive(8'h55, 1, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: Parity no error
    task test_parity_no_error;
        begin
            $display("Test: parity_no_error");
            reset_dut();
            // Correct parity in even mode
            send_frame(8'hA5, 1, 2'b01, 1, 8, 0, 0);
            check_receive(8'hA5, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 8: 7-bit data with parity
    task test_7bit_parity;
        begin
            $display("Test: 7bit_parity");
            reset_dut();
            // 7-bit data with odd parity (bit7=0 for 7-bit mode)
            send_frame(8'h55, 1, 2'b00, 1, 7, 0, 0);
            check_receive(8'h55, 0, 7);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 9: Two stop bits with parity
    task test_two_stop_parity;
        begin
            $display("Test: two_stop_parity");
            reset_dut();
            // 8-bit data, even parity, 2 stop bits
            send_frame(8'hAA, 1, 2'b01, 2, 8, 0, 0);
            check_receive(8'hAA, 0, 8);
            test_count = test_count + 1;
        end
    endtask
    
    // Test 10: Parity error with 7-bit data
    task test_7bit_parity_error;
        begin
            $display("Test: 7bit_parity_error");
            reset_dut();
            // 7-bit data with forced parity error
            send_frame(8'h55, 1, 2'b00, 1, 7, 1, 0);
            check_receive(8'h55, 1, 7);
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
        
        // Run all tests
        test_parity_disabled();
        test_odd_mode();
        test_even_mode();
        test_stick_mode_zero();
        test_stick_mode_one();
        test_parity_error();
        test_parity_no_error();
        test_7bit_parity();
        test_two_stop_parity();
        test_7bit_parity_error();
        
        // All tests passed
        $display("PASS: [REQ_PARITY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_PARITY] Testbench timeout");
    end

endmodule
