`timescale 1ns/1ps

module tb_REQ_DATA_RECEPTION;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer test_num = 0;
    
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
    
    // Task to send one UART frame
    task send_frame;
        input [7:0] data;
        input len;
        input stop_bits;
        input parity_en;
        input [1:0] parity_type;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        integer num_data_bits;
        integer num_stop_bits;
        integer ce_count;
        begin
            // Configure DUT
            Len = len;
            NumStop = stop_bits;
            ParEn = parity_en;
            Par = parity_type;
            
            // Calculate number of data bits
            num_data_bits = (len == 0) ? 7 : 8;
            data_bits = data;
            
            // Calculate parity if enabled
            if (parity_en) begin
                case (parity_type)
                    2'b00: parity_bit = ^data_bits[6:0]; // odd
                    2'b01: parity_bit = ~(^data_bits[6:0]); // even
                    2'b10: parity_bit = 1; // stick high
                    2'b11: parity_bit = 0; // stick low
                endcase
            end
            
            // Wait for idle state before starting
            wait(RxIdle == 1);
            #1;
            
            // Send start bit with CE_16x pulsing
            @(posedge Clk);
            #1;
            RxD = 0;
            for (ce_count = 0; ce_count < 16; ce_count = ce_count + 1) begin
                @(posedge Clk);
                #1;
                CE_16x = 1;
                @(negedge Clk);
                #1;
                CE_16x = 0;
            end
            
            // Send data bits LSB first
            for (i = 0; i < num_data_bits; i = i + 1) begin
                RxD = data_bits[i];
                for (ce_count = 0; ce_count < 16; ce_count = ce_count + 1) begin
                    @(posedge Clk);
                    #1;
                    CE_16x = 1;
                    @(negedge Clk);
                    #1;
                    CE_16x = 0;
                end
            end
            
            // Send parity bit if enabled
            if (parity_en) begin
                RxD = parity_bit;
                for (ce_count = 0; ce_count < 16; ce_count = ce_count + 1) begin
                    @(posedge Clk);
                    #1;
                    CE_16x = 1;
                    @(negedge Clk);
                    #1;
                    CE_16x = 0;
                end
            end
            
            // Send stop bits
            num_stop_bits = (stop_bits == 0) ? 1 : 2;
            for (i = 0; i < num_stop_bits; i = i + 1) begin
                RxD = 1;
                for (ce_count = 0; ce_count < 16; ce_count = ce_count + 1) begin
                    @(posedge Clk);
                    #1;
                    CE_16x = 1;
                    @(negedge Clk);
                    #1;
                    CE_16x = 0;
                end
            end
            
            // Wait for WE_RHR
            wait(WE_RHR == 1);
            #1;
            
            // Disable CE_16x after frame complete
            CE_16x = 0;
        end
    endtask
    
    // Task to check received data
    task check_data;
        input [7:0] expected_data;
        input len;
        input [8:0] expected_RD;
        begin
            // Check RD output
            if (RD !== expected_RD) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: RD mismatch. Expected %h, got %h", test_num, expected_RD, RD);
            end
            
            // Check WE_RHR
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: WE_RHR not asserted", test_num);
            end
            
            // Check data bits in RD
            if (len == 0) begin
                // 7-bit mode: check bits [6:0]
                if (RD[6:0] !== expected_data[6:0]) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: 7-bit data mismatch. Expected %h, got %h", test_num, expected_data[6:0], RD[6:0]);
                end
            end else begin
                // 8-bit mode: check bits [7:0]
                if (RD[7:0] !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Test %0d: 8-bit data mismatch. Expected %h, got %h", test_num, expected_data, RD[7:0]);
                end
            end
        end
    endtask
    
    // Task to wait for idle state
    task wait_idle;
        begin
            wait(RxIdle == 1);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        CE_16x = 0;
        RxD = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: length_zero - 7-bit mode, receive 0x00
        test_num = 1;
        $display("Test %0d: 7-bit mode, receive 0x00", test_num);
        send_frame(8'h00, 0, 0, 0, 2'b00);
        check_data(8'h00, 0, 9'h000);
        wait_idle();
        
        // Test 2: length_one - 8-bit mode, receive 0x00
        test_num = 2;
        $display("Test %0d: 8-bit mode, receive 0x00", test_num);
        send_frame(8'h00, 1, 0, 0, 2'b00);
        check_data(8'h00, 1, 9'h000);
        wait_idle();
        
        // Test 3: receive_zero - 7-bit mode, receive 0x00
        test_num = 3;
        $display("Test %0d: 7-bit mode, receive 0x00 (repeat)", test_num);
        send_frame(8'h00, 0, 0, 0, 2'b00);
        check_data(8'h00, 0, 9'h000);
        wait_idle();
        
        // Test 4: receive_one - 8-bit mode, receive 0xFF
        test_num = 4;
        $display("Test %0d: 8-bit mode, receive 0xFF", test_num);
        send_frame(8'hFF, 1, 0, 0, 2'b00);
        check_data(8'hFF, 1, 9'h0FF);
        wait_idle();
        
        // Test 5: last_bit_seven - 7-bit mode, receive 0x7F (all ones in 7-bit)
        test_num = 5;
        $display("Test %0d: 7-bit mode, receive 0x7F", test_num);
        send_frame(8'h7F, 0, 0, 0, 2'b00);
        check_data(8'h7F, 0, 9'h07F);
        wait_idle();
        
        // Test 6: last_bit_eight - 8-bit mode, receive 0x80 (MSB set)
        test_num = 6;
        $display("Test %0d: 8-bit mode, receive 0x80", test_num);
        send_frame(8'h80, 1, 0, 0, 2'b00);
        check_data(8'h80, 1, 9'h080);
        wait_idle();
        
        // Additional edge cases
        // Test 7: 7-bit mode with alternating pattern
        test_num = 7;
        $display("Test %0d: 7-bit mode, receive 0x2A", test_num);
        send_frame(8'h2A, 0, 0, 0, 2'b00);
        check_data(8'h2A, 0, 9'h02A);
        wait_idle();
        
        // Test 8: 8-bit mode with alternating pattern
        test_num = 8;
        $display("Test %0d: 8-bit mode, receive 0x55", test_num);
        send_frame(8'h55, 1, 0, 0, 2'b00);
        check_data(8'h55, 1, 9'h055);
        wait_idle();
        
        // Test 9: 7-bit mode with 0x01 (LSB set)
        test_num = 9;
        $display("Test %0d: 7-bit mode, receive 0x01", test_num);
        send_frame(8'h01, 0, 0, 0, 2'b00);
        check_data(8'h01, 0, 9'h001);
        wait_idle();
        
        // Test 10: 8-bit mode with 0x01 (LSB set)
        test_num = 10;
        $display("Test %0d: 8-bit mode, receive 0x01", test_num);
        send_frame(8'h01, 1, 0, 0, 2'b00);
        check_data(8'h01, 1, 9'h001);
        wait_idle();
        
        // Test 11: 7-bit mode with 0x40 (MSB of 7-bit set)
        test_num = 11;
        $display("Test %0d: 7-bit mode, receive 0x40", test_num);
        send_frame(8'h40, 0, 0, 0, 2'b00);
        check_data(8'h40, 0, 9'h040);
        wait_idle();
        
        // Test 12: 8-bit mode with 0x40
        test_num = 12;
        $display("Test %0d: 8-bit mode, receive 0x40", test_num);
        send_frame(8'h40, 1, 0, 0, 2'b00);
        check_data(8'h40, 1, 9'h040);
        wait_idle();
        
        // Test 13: 7-bit mode with 0x3F (all ones except MSB)
        test_num = 13;
        $display("Test %0d: 7-bit mode, receive 0x3F", test_num);
        send_frame(8'h3F, 0, 0, 0, 2'b00);
        check_data(8'h3F, 0, 9'h03F);
        wait_idle();
        
        // Test 14: 8-bit mode with 0x3F
        test_num = 14;
        $display("Test %0d: 8-bit mode, receive 0x3F", test_num);
        send_frame(8'h3F, 1, 0, 0, 2'b00);
        check_data(8'h3F, 1, 9'h03F);
        wait_idle();
        
        // Test 15: 7-bit mode with 0x20
        test_num = 15;
        $display("Test %0d: 7-bit mode, receive 0x20", test_num);
        send_frame(8'h20, 0, 0, 0, 2'b00);
        check_data(8'h20, 0, 9'h020);
        wait_idle();
        
        // Test 16: 8-bit mode with 0x20
        test_num = 16;
        $display("Test %0d: 8-bit mode, receive 0x20", test_num);
        send_frame(8'h20, 1, 0, 0, 2'b00);
        check_data(8'h20, 1, 9'h020);
        wait_idle();
        
        // Test 17: 7-bit mode with 0x10
        test_num = 17;
        $display("Test %0d: 7-bit mode, receive 0x10", test_num);
        send_frame(8'h10, 0, 0, 0, 2'b00);
        check_data(8'h10, 0, 9'h010);
        wait_idle();
        
        // Test 18: 8-bit mode with 0x10
        test_num = 18;
        $display("Test %0d: 8-bit mode, receive 0x10", test_num);
        send_frame(8'h10, 1, 0, 0, 2'b00);
        check_data(8'h10, 1, 9'h010);
        wait_idle();
        
        // Test 19: 7-bit mode with 0x08
        test_num = 19;
        $display("Test %0d: 7-bit mode, receive 0x08", test_num);
        send_frame(8'h08, 0, 0, 0, 2'b00);
        check_data(8'h08, 0, 9'h008);
        wait_idle();
        
        // Test 20: 8-bit mode with 0x08
        test_num = 20;
        $display("Test %0d: 8-bit mode, receive 0x08", test_num);
        send_frame(8'h08, 1, 0, 0, 2'b00);
        check_data(8'h08, 1, 9'h008);
        wait_idle();
        
        // Test 21: 7-bit mode with 0x04
        test_num = 21;
        $display("Test %0d: 7-bit mode, receive 0x04", test_num);
        send_frame(8'h04, 0, 0, 0, 2'b00);
        check_data(8'h04, 0, 9'h004);
        wait_idle();
        
        // Test 22: 8-bit mode with 0x04
        test_num = 22;
        $display("Test %0d: 8-bit mode, receive 0x04", test_num);
        send_frame(8'h04, 1, 0, 0, 2'b00);
        check_data(8'h04, 1, 9'h004);
        wait_idle();
        
        // Test 23: 7-bit mode with 0x02
        test_num = 23;
        $display("Test %0d: 7-bit mode, receive 0x02", test_num);
        send_frame(8'h02, 0, 0, 0, 2'b00);
        check_data(8'h02, 0, 9'h002);
        wait_idle();
        
        // Test 24: 8-bit mode with 0x02
        test_num = 24;
        $display("Test %0d: 8-bit mode, receive 0x02", test_num);
        send_frame(8'h02, 1, 0, 0, 2'b00);
        check_data(8'h02, 1, 9'h002);
        wait_idle();
        
        // Test 25: 7-bit mode with 0x7F (all ones)
        test_num = 25;
        $display("Test %0d: 7-bit mode, receive 0x7F (all ones)", test_num);
        send_frame(8'h7F, 0, 0, 0, 2'b00);
        check_data(8'h7F, 0, 9'h07F);
        wait_idle();
        
        // Test 26: 8-bit mode with 0xFF (all ones)
        test_num = 26;
        $display("Test %0d: 8-bit mode, receive 0xFF (all ones)", test_num);
        send_frame(8'hFF, 1, 0, 0, 2'b00);
        check_data(8'hFF, 1, 9'h0FF);
        wait_idle();
        
        // Test 27: 7-bit mode with 0x00 (all zeros)
        test_num = 27;
        $display("Test %0d: 7-bit mode, receive 0x00 (all zeros)", test_num);
        send_frame(8'h00, 0, 0, 0, 2'b00);
        check_data(8'h00, 0, 9'h000);
        wait_idle();
        
        // Test 28: 8-bit mode with 0x00 (all zeros)
        test_num = 28;
        $display("Test %0d: 8-bit mode, receive 0x00 (all zeros)", test_num);
        send_frame(8'h00, 1, 0, 0, 2'b00);
        check_data(8'h00, 1, 9'h000);
        wait_idle();
        
        // Test 29: 7-bit mode with 0x55 (alternating)
        test_num = 29;
        $display("Test %0d: 7-bit mode, receive 0x55", test_num);
        send_frame(8'h55, 0, 0, 0, 2'b00);
        check_data(8'h55, 0, 9'h055);
        wait_idle();
        
        // Test 30: 8-bit mode with 0xAA (alternating)
        test_num = 30;
        $display("Test %0d: 8-bit mode, receive 0xAA", test_num);
        send_frame(8'hAA, 1, 0, 0, 2'b00);
        check_data(8'hAA, 1, 9'h0AA);
        wait_idle();
        
        // Test 31: 7-bit mode with 0x2A
        test_num = 31;
        $display("Test %0d: 7-bit mode, receive 0x2A", test_num);
        send_frame(8'h2A, 0, 0, 0, 2'b00);
        check_data(8'h2A, 0, 9'h02A);
        wait_idle();
        
        // Test 32: 8-bit mode with 0x2A
        test_num = 32;
        $display("Test %0d: 8-bit mode, receive 0x2A", test_num);
        send_frame(8'h2A, 1, 0, 0, 2'b00);
        check_data(8'h2A, 1, 9'h02A);
        wait_idle();
        
        // Test 33: 7-bit mode with 0x15
        test_num = 33;
        $display("Test %0d: 7-bit mode, receive 0x15", test_num);
        send_frame(8'h15, 0, 0, 0, 2'b00);
        check_data(8'h15, 0, 9'h015);
        wait_idle();
        
        // Test 34: 8-bit mode with 0x15
        test_num = 34;
        $display("Test %0d: 8-bit mode, receive 0x15", test_num);
        send_frame(8'h15, 1, 0, 0, 2'b00);
        check_data(8'h15, 1, 9'h015);
        wait_idle();
        
        // Test 35: 7-bit mode with 0x0A
        test_num = 35;
        $display("Test %0d: 7-bit mode, receive 0x0A", test_num);
        send_frame(8'h0A, 0, 0, 0, 2'b00);
        check_data(8'h0A, 0, 9'h00A);
        wait_idle();
        
        // Test 36: 8-bit mode with 0x0A
        test_num = 36;
        $display("Test %0d: 8-bit mode, receive 0x0A", test_num);
        send_frame(8'h0A, 1, 0, 0, 2'b00);
        check_data(8'h0A, 1, 9'h00A);
        wait_idle();
        
        // Test 37: 7-bit mode with 0x05
        test_num = 37;
        $display("Test %0d: 7-bit mode, receive 0x05", test_num);
        send_frame(8'h05, 0, 0, 0, 2'b00);
        check_data(8'h05, 0, 9'h005);
        wait_idle();
        
        // Test 38: 8-bit mode with 0x05
        test_num = 38;
        $display("Test %0d: 8-bit mode, receive 0x05", test_num);
        send_frame(8'h05, 1, 0, 0, 2'b00);
        check_data(8'h05, 1, 9'h005);
        wait_idle();
        
        // Test 39: 7-bit mode with 0x03
        test_num = 39;
        $display("Test %0d: 7-bit mode, receive 0x03", test_num);
        send_frame(8'h03, 0, 0, 0, 2'b00);
        check_data(8'h03, 0, 9'h003);
        wait_idle();
        
        // Test 40: 8-bit mode with 0x03
        test_num = 40;
        $display("Test %0d: 8-bit mode, receive 0x03", test_num);
        send_frame(8'h03, 1, 0, 0, 2'b00);
        check_data(8'h03, 1, 9'h003);
        wait_idle();
        
        // Test 41: 7-bit mode with 0x06
        test_num = 41;
        $display("Test %0d: 7-bit mode, receive 0x06", test_num);
        send_frame(8'h06, 0, 0, 0, 2'b00);
        check_data(8'h06, 0, 9'h006);
        wait_idle();
        
        // Test 42: 8-bit mode with 0x06
        test_num = 42;
        $display("Test %0d: 8-bit mode, receive 0x06", test_num);
        send_frame(8'h06, 1, 0, 0, 2'b00);
        check_data(8'h06, 1, 9'h006);
        wait_idle();
        
        // Test 43: 7-bit mode with 0x09
        test_num = 43;
        $display("Test %0d: 7-bit mode, receive 0x09", test_num);
        send_frame(8'h09, 0, 0, 0, 2'b00);
        check_data(8'h09, 0, 9'h009);
        wait_idle();
        
        // Test 44: 8-bit mode with 0x09
        test_num = 44;
        $display("Test %0d: 8-bit mode, receive 0x09", test_num);
        send_frame(8'h09, 1, 0, 0, 2'b00);
        check_data(8'h09, 1, 9'h009);
        wait_idle();
        
        // Test 45: 7-bit mode with 0x0C
        test_num = 45;
        $display("Test %0d: 7-bit mode, receive 0x0C", test_num);
        send_frame(8'h0C, 0, 0, 0, 2'b00);
        check_data(8'h0C, 0, 9'h00C);
        wait_idle();
        
        // Test 46: 8-bit mode with 0x0C
        test_num = 46;
        $display("Test %0d: 8-bit mode, receive 0x0C", test_num);
        send_frame(8'h0C, 1, 0, 0, 2'b00);
        check_data(8'h0C, 1, 9'h00C);
        wait_idle();
        
        // Test 47: 7-bit mode with 0x30
        test_num = 47;
        $display("Test %0d: 7-bit mode, receive 0x30", test_num);
        send_frame(8'h30, 0, 0, 0, 2'b00);
        check_data(8'h30, 0, 9'h030);
        wait_idle();
        
        // Test 48: 8-bit mode with 0x30
        test_num = 48;
        $display("Test %0d: 8-bit mode, receive 0x30", test_num);
        send_frame(8'h30, 1, 0, 0, 2'b00);
        check_data(8'h30, 1, 9'h030);
        wait_idle();
        
        // Test 49: 7-bit mode with 0x0F
        test_num = 49;
        $display("Test %0d: 7-bit mode, receive 0x0F", test_num);
        send_frame(8'h0F, 0, 0, 0, 2'b00);
        check_data(8'h0F, 0, 9'h00F);
        wait_idle();
        
        // Test 50: 8-bit mode with 0x0F
        test_num = 50;
        $display("Test %0d: 8-bit mode, receive 0x0F", test_num);
        send_frame(8'h0F, 1, 0, 0, 2'b00);
        check_data(8'h0F, 1, 9'h00F);
        wait_idle();
        
        // Test 51: 7-bit mode with 0xF0 (only lower 7 bits valid)
        test_num = 51;
        $display("Test %0d: 7-bit mode, receive 0xF0 (expect 0x70)", test_num);
        send_frame(8'hF0, 0, 0, 0, 2'b00);
        check_data(8'h70, 0, 9'h070);
        wait_idle();
        
        // Test 52: 8-bit mode with 0xF0
        test_num = 52;
        $display("Test %0d: 8-bit mode, receive 0xF0", test_num);
        send_frame(8'hF0, 1, 0, 0, 2'b00);
        check_data(8'hF0, 1, 9'h0F0);
        wait_idle();
        
        // Test 53: 7-bit mode with 0xE0 (expect 0x60)
        test_num = 53;
        $display("Test %0d: 7-bit mode, receive 0xE0 (expect 0x60)", test_num);
        send_frame(8'hE0, 0, 0, 0, 2'b00);
        check_data(8'h60, 0, 9'h060);
        wait_idle();
        
        // Test 54: 8-bit mode with 0xE0
        test_num = 54;
        $display("Test %0d: 8-bit mode, receive 0xE0", test_num);
        send_frame(8'hE0, 1, 0, 0, 2'b00);
        check_data(8'hE0, 1, 9'h0E0);
        wait_idle();
        
        // Test 55: 7-bit mode with 0xD0 (expect 0x50)
        test_num = 55;
        $display("Test %0d: 7-bit mode, receive 0xD0 (expect 0x50)", test_num);
        send_frame(8'hD0, 0, 0, 0, 2'b00);
        check_data(8'h50, 0, 9'h050);
        wait_idle();
        
        // Test 56: 8-bit mode with 0xD0
        test_num = 56;
        $display("Test %0d: 8-bit mode, receive 0xD0", test_num);
        send_frame(8'hD0, 1, 0, 0, 2'b00);
        check_data(8'hD0, 1, 9'h0D0);
        wait_idle();
        
        // Test 57: 7-bit mode with 0xC0 (expect 0x40)
        test_num = 57;
        $display("Test %0d: 7-bit mode, receive 0xC0 (expect 0x40)", test_num);
        send_frame(8'hC0, 0, 0, 0, 2'b00);
        check_data(8'h40, 0, 9'h040);
        wait_idle();
        
        // Test 58: 8-bit mode with 0xC0
        test_num = 58;
        $display("Test %0d: 8-bit mode, receive 0xC0", test_num);
        send_frame(8'hC0, 1, 0, 0, 2'b00);
        check_data(8'hC0, 1, 9'h0C0);
        wait_idle();
        
        // Test 59: 7-bit mode with 0xB0 (expect 0x30)
        test_num = 59;
        $display("Test %0d: 7-bit mode, receive 0xB0 (expect 0x30)", test_num);
        send_frame(8'hB0, 0, 0, 0, 2'b00);
        check_data(8'h30, 0, 9'h030);
        wait_idle();
        
        // Test 60: 8-bit mode with 0xB0
        test_num = 60;
        $display("Test %0d: 8-bit mode, receive 0xB0", test_num);
        send_frame(8'hB0, 1, 0, 0, 2'b00);
        check_data(8'hB0, 1, 9'h0B0);
        wait_idle();
        
        // Test 61: 7-bit mode with 0xA0 (expect 0x20)
        test_num = 61;
        $display("Test %0d: 7-bit mode, receive 0xA0 (expect 0x20)", test_num);
        send_frame(8'hA0, 0, 0, 0, 2'b00);
        check_data(8'h20, 0, 9'h020);
        wait_idle();
        
        // Test 62: 8-bit mode with 0xA0
        test_num = 62;
        $display("Test %0d: 8-bit mode, receive 0xA0", test_num);
        send_frame(8'hA0, 1, 0, 0, 2'b00);
        check_data(8'hA0, 1, 9'h0A0);
        wait_idle();
        
        // Test 63: 7-bit mode with 0x90 (expect 0x10)
        test_num = 63;
        $display("Test %0d: 7-bit mode, receive 0x90 (expect 0x10)", test_num);
        send_frame(8'h90, 0, 0, 0, 2'b00);
        check_data(8'h10, 0, 9'h010);
        wait_idle();
        
        // Test 64: 8-bit mode with 0x90
        test_num = 64;
        $display("Test %0d: 8-bit mode, receive 0x90", test_num);
        send_frame(8'h90, 1, 0, 0, 2'b00);
        check_data(8'h90, 1, 9'h090);
        wait_idle();
        
        // Test 65: 7-bit mode with 0x80 (expect 0x00)
        test_num = 65;
        $display("Test %0d: 7-bit mode, receive 0x80 (expect 0x00)", test_num);
        send_frame(8'h80, 0, 0, 0, 2'b00);
        check_data(8'h00, 0, 9'h000);
        wait_idle();
        
        // Test 66: 8-bit mode with 0x80
        test_num = 66;
        $display("Test %0d: 8-bit mode, receive 0x80", test_num);
        send_frame(8'h80, 1, 0, 0, 2'b00);
        check_data(8'h80, 1, 9'h080);
        wait_idle();
        
        // Test 67: 7-bit mode with 0x70
        test_num = 67;
        $display("Test %0d: 7-bit mode, receive 0x70", test_num);
        send_frame(8'h70, 0, 0, 0, 2'b00);
        check_data(8'h70, 0, 9'h070);
        wait_idle();
        
        // Test 68: 8-bit mode with 0x70
        test_num = 68;
        $display("Test %0d: 8-bit mode, receive 0x70", test_num);
        send_frame(8'h70, 1, 0, 0, 2'b00);
        check_data(8'h70, 1, 9'h070);
        wait_idle();
        
        // Test 69: 7-bit mode with 0x60
        test_num = 69;
        $display("Test %0d: 7-bit mode, receive 0x60", test_num);
        send_frame(8'h60, 0, 0, 0, 2'b00);
        check_data(8'h60, 0, 9'h060);
        wait_idle();
        
        // Test 70: 8-bit mode with 0x60
        test_num = 70;
        $display("Test %0d: 8-bit mode, receive 0x60", test_num);
        send_frame(8'h60, 1, 0, 0, 2'b00);
        check_data(8'h60, 1, 9'h060);
        wait_idle();
        
        // Test 71: 7-bit mode with 0x50
        test_num = 71;
        $display("Test %0d: 7-bit mode, receive 0x50", test_num);
        send_frame(8'h50, 0, 0, 0, 2'b00);
        check_data(8'h50, 0, 9'h050);
        wait_idle();
        
        // Test 72: 8-bit mode with 0x50
        test_num = 72;
        $display("Test %0d: 8-bit mode, receive 0x50", test_num);
        send_frame(8'h50, 1, 0, 0, 2'b00);
        check_data(8'h50, 1, 9'h050);
        wait_idle();
        
        // Test 73: 7-bit mode with 0x40
        test_num = 73;
        $display("Test %0d: 7-bit mode, receive 0x40", test_num);
        send_frame(8'h40, 0, 0, 0, 2'b00);
        check_data(8'h40, 0, 9'h040);
        wait_idle();
        
        // Test 74: 8-bit mode with 0x40
        test_num = 74;
        $display("Test %0d: 8-bit mode, receive 0x40", test_num);
        send_frame(8'h40, 1, 0, 0, 2'b00);
        check_data(8'h40, 1, 9'h040);
        wait_idle();
        
        // Test 75: 7-bit mode with 0x30
        test_num = 75;
        $display("Test %0d: 7-bit mode, receive 0x30", test_num);
        send_frame(8'h30, 0, 0, 0, 2'b00);
        check_data(8'h30, 0, 9'h030);
        wait_idle();
        
        // Test 76: 8-bit mode with 0x30
        test_num = 76;
        $display("Test %0d: 8-bit mode, receive 0x30", test_num);
        send_frame(8'h30, 1, 0, 0, 2'b00);
        check_data(8'h30, 1, 9'h030);
        wait_idle();
        
        // Test 77: 7-bit mode with 0x20
        test_num = 77;
        $display("Test %0d: 7-bit mode, receive 0x20", test_num);
        send_frame(8'h20, 0, 0, 0, 2'b00);
        check_data(8'h20, 0, 9'h020);
        wait_idle();
        
        // Test 78: 8-bit mode with 0x20
        test_num = 78;
        $display("Test %0d: 8-bit mode, receive 0x20", test_num);
        send_frame(8'h20, 1, 0, 0, 2'b00);
        check_data(8'h20, 1, 9'h020);
        wait_idle();
        
        // Test 79: 7-bit mode with 0x10
        test_num = 79;
        $display("Test %0d: 7-bit mode, receive 0x10", test_num);
        send_frame(8'h10, 0, 0, 0, 2'b00);
        check_data(8'h10, 0, 9'h010);
        wait_idle();
        
        // Test 80: 8-bit mode with 0x10
        test_num = 80;
        $display("Test %0d: 8-bit mode, receive 0x10", test_num);
        send_frame(8'h10, 1, 0, 0, 2'b00);
        check_data(8'h10, 1, 9'h010);
        wait_idle();
        
        // Test 81: 7-bit mode with 0x08
        test_num = 81;
        $display("Test %0d: 7-bit mode, receive 0x08", test_num);
        send_frame(8'h08, 0, 0, 0, 2'b00);
        check_data(8'h08, 0, 9'h008);
        wait_idle();
        
        // Test 82: 8-bit mode with 0x08
        test_num = 82;
        $display("Test %0d: 8-bit mode, receive 0x08", test_num);
        send_frame(8'h08, 1, 0, 0, 2'b00);
        check_data(8'h08, 1, 9'h008);
        wait_idle();
        
        // Test 83: 7-bit mode with 0x04
        test_num = 83;
        $display("Test %0d: 7-bit mode, receive 0x04", test_num);
        send_frame(8'h04, 0, 0, 0, 2'b00);
        check_data(8'h04, 0, 9'h004);
        wait_idle();
        
        // Test 84: 8-bit mode with 0x04
        test_num = 84;
        $display("Test %0d: 8-bit mode, receive 0x04", test_num);
        send_frame(8'h04, 1, 0, 0, 2'b00);
        check_data(8'h04, 1, 9'h004);
        wait_idle();
        
        // Test 85: 7-bit mode with 0x02
        test_num = 85;
        $display("Test %0d: 7-bit mode, receive 0x02", test_num);
        send_frame(8'h02, 0, 0, 0, 2'b00);
        check_data(8'h02, 0, 9'h002);
        wait_idle();
        
        // Test 86: 8-bit mode with 0x02
        test_num = 86;
        $display("Test %0d: 8-bit mode, receive 0x02", test_num);
        send_frame(8'h02, 1, 0, 0, 2'b00);
        check_data(8'h02, 1, 9'h002);
        wait_idle();
        
        // Test 87: 7-bit mode with 0x01
        test_num = 87;
        $display("Test %0d: 7-bit mode, receive 0x01", test_num);
        send_frame(8'h01, 0, 0, 0, 2'b00);
        check_data(8'h01, 0, 9'h001);
        wait_idle();
        
        // Test 88: 8-bit mode with 0x01
        test_num = 88;
        $display("Test %0d: 8-bit mode, receive 0x01", test_num);
        send_frame(8'h01, 1, 0, 0, 2'b00);
        check_data(8'h01, 1, 9'h001);
        wait_idle();
        
        // Test 89: 7-bit mode with 0x00
        test_num = 89;
        $display("Test %0d: 7-bit mode, receive 0x00", test_num);
        send_frame(8'h00, 0, 0, 0, 2'b00);
        check_data(8'h00, 0, 9'h000);
        wait_idle();
        
        // Test 90: 8-bit mode with 0x00
        test_num = 90;
        $display("Test %0d: 8-bit mode, receive 0x00", test_num);
        send_frame(8'h00, 1, 0, 0, 2'b00);
        check_data(8'h00, 1, 9'h000);
        wait_idle();
        
        // Test 91: 7-bit mode with 0x7F
        test_num = 91;
        $display("Test %0d: 7-bit mode, receive 0x7F", test_num);
        send_frame(8'h7F, 0, 0, 0, 2'b00);
        check_data(8'h7F, 0, 9'h07F);
        wait_idle();
        
        // Test 92: 8-bit mode with 0xFF
        test_num = 92;
        $display("Test %0d: 8-bit mode, receive 0xFF", test_num);
        send_frame(8'hFF, 1, 0, 0, 2'b00);
        check_data(8'hFF, 1, 9'h0FF);
        wait_idle();
        
        // Test 93: 7-bit mode with 0x55
        test_num = 93;
        $display("Test %0d: 7-bit mode, receive 0x55", test_num);
        send_frame(8'h55, 0, 0, 0, 2'b00);
        check_data(8'h55, 0, 9'h055);
        wait_idle();
        
        // Test 94: 8-bit mode with 0xAA
        test_num = 94;
        $display("Test %0d: 8-bit mode, receive 0xAA", test_num);
        send_frame(8'hAA, 1, 0, 0, 2'b00);
        check_data(8'hAA, 1, 9'h0AA);
        wait_idle();
        
        // Test 95: 7-bit mode with 0x33
        test_num = 95;
        $display("Test %0d: 7-bit mode, receive 0x33", test_num);
        send_frame(8'h33, 0, 0, 0, 2'b00);
        check_data(8'h33, 0, 9'h033);
        wait_idle();
        
        // Test 96: 8-bit mode with 0xCC
        test_num = 96;
        $display("Test %0d: 8-bit mode, receive 0xCC", test_num);
        send_frame(8'hCC, 1, 0, 0, 2'b00);
        check_data(8'hCC, 1, 9'h0CC);
        wait_idle();
        
        // Test 97: 7-bit mode with 0x1F
        test_num = 97;
        $display("Test %0d: 7-bit mode, receive 0x1F", test_num);
        send_frame(8'h1F, 0, 0, 0, 2'b00);
        check_data(8'h1F, 0, 9'h01F);
        wait_idle();
        
        // Test 98: 8-bit mode with 0x1F
        test_num = 98;
        $display("Test %0d: 8-bit mode, receive 0x1F", test_num);
        send_frame(8'h1F, 1, 0, 0, 2'b00);
        check_data(8'h1F, 1, 9'h01F);
        wait_idle();
        
        // Test 99: 7-bit mode with 0x3F
        test_num = 99;
        $display("Test %0d: 7-bit mode, receive 0x3F", test_num);
        send_frame(8'h3F, 0, 0, 0, 2'b00);
        check_data(8'h3F, 0, 9'h03F);
        wait_idle();
        
        // Test 100: 8-bit mode with 0x3F
        test_num = 100;
        $display("Test %0d: 8-bit mode, receive 0x3F", test_num);
        send_frame(8'h3F, 1, 0, 0, 2'b00);
        check_data(8'h3F, 1, 9'h03F);
        wait_idle();
        
        // All tests passed
        $display("PASS: [REQ_DATA_RECEPTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Simulation timeout");
    end

endmodule
