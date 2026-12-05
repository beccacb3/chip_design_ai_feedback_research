module tb_REQ_DATA_RECEPTION;
    // DUT signals
    logic Rst, Clk, CE_16x, Len, NumStop, ParEn;
    logic [1:0] Par;
    logic RxD;
    logic [8:0] RD;
    logic WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    logic [7:0] tx_data;
    logic [8:0] expected_RD;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    localparam BITS_PER_FRAME = 16;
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
            // Hold bit for 16 clock cycles, sample in middle
            for (i = 0; i < BITS_PER_FRAME; i++) begin
                @(posedge Clk);
                #(CLK_PERIOD/4); // Sample away from edge
            end
        end
    endtask
    
    // Task to send a UART frame (LSB first)
    task send_frame(input [7:0] data, input logic len_bit, input logic [1:0] parity_type, input logic parity_en);
        integer i;
        logic parity_bit;
        logic [7:0] data_bits;
        begin
            // Start bit
            send_bit(0);
            
            // Data bits - LSB first
            data_bits = data;
            for (i = 0; i < (len_bit ? 8 : 7); i++) begin
                send_bit(data_bits[i]);
            end
            
            // Parity bit if enabled
            if (parity_en) begin
                // Calculate parity over actual data bits
                parity_bit = 0;
                for (i = 0; i < (len_bit ? 8 : 7); i++) begin
                    parity_bit = parity_bit ^ data_bits[i];
                end
                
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
            while (!WE_RHR && timeout < 300) begin
                @(posedge Clk);
                #(CLK_PERIOD/4);
                timeout++;
            end
            if (timeout >= 300) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for WE_RHR");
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
            #(CLK_PERIOD/4);
            Rst = 0;
            // Wait for DUT to enter idle state
            repeat (10) @(posedge Clk);
            #(CLK_PERIOD/4);
        end
    endtask
    
    // Task to check received data
    task check_data(input [8:0] expected, input string test_name);
        begin
            if (RD !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: Expected RD=%h, got %h", test_name, expected, RD);
            end
            if (!WE_RHR) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] %s: WE_RHR not asserted", test_name);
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
        $finish;
    end
    
endmodule
