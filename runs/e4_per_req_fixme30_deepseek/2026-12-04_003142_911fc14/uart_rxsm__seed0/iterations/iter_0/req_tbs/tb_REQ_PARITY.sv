module tb_REQ_PARITY;
    // DUT signals
    logic Rst, Clk, CE_16x, Len, NumStop, ParEn;
    logic [1:0] Par;
    logic RxD;
    logic [8:0] RD;
    logic WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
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
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to reset DUT
    task reset_dut();
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        Len = 1;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to send one UART frame
    // data: 7 or 8 bits (based on len_param)
    // parity_en: 0/1
    // parity_type: 00=odd, 01=even, 10=stick0, 11=stick1
    // stop_bits: 0=1 stop, 1=2 stops
    // data_bits: actual data to send
    // expected_parity_error: 1 if we expect parity error
    task send_frame(
        input logic len_param,
        input logic parity_en,
        input logic [1:0] parity_type,
        input logic stop_bits,
        input logic [7:0] data_bits,
        input logic expected_parity_error
    );
        integer i;
        logic [7:0] data_to_send;
        logic parity_bit;
        logic [7:0] data_mask;
        logic [7:0] actual_data;
        logic expected_parity;
        
        // Configure DUT
        Len = len_param;
        ParEn = parity_en;
        Par = parity_type;
        NumStop = stop_bits;
        
        // Wait for idle
        @(posedge Clk);
        #1;
        if (!RxIdle) begin
            $fatal(1, "FAIL: [REQ_PARITY] DUT not idle before frame");
        end
        
        // Prepare data
        data_mask = len_param ? 8'hFF : 8'h7F;
        data_to_send = data_bits & data_mask;
        actual_data = data_to_send;
        
        // Calculate expected parity
        if (parity_en) begin
            case (parity_type)
                2'b00: expected_parity = ^actual_data; // odd
                2'b01: expected_parity = ~^actual_data; // even
                2'b10: expected_parity = 0; // stick 0
                2'b11: expected_parity = 1; // stick 1
                default: expected_parity = 0;
            endcase
        end else begin
            expected_parity = 0;
        end
        
        // Send start bit
        RxD = 0;
        repeat (16) @(posedge Clk);
        #1;
        
        // Send data bits LSB first
        for (i = 0; i < (len_param ? 8 : 7); i++) begin
            RxD = data_to_send[i];
            repeat (16) @(posedge Clk);
            #1;
        end
        
        // Send parity bit if enabled
        if (parity_en) begin
            // If expecting parity error, flip the bit
            if (expected_parity_error) begin
                RxD = ~expected_parity;
            end else begin
                RxD = expected_parity;
            end
            repeat (16) @(posedge Clk);
            #1;
        end
        
        // Send stop bit(s)
        RxD = 1;
        repeat (16) @(posedge Clk);
        #1;
        if (stop_bits) begin
            repeat (16) @(posedge Clk);
            #1;
        end
        
        // Wait for WE_RHR
        wait (WE_RHR == 1);
        @(posedge Clk);
        #1;
        
        // Check received data
        if (RD[7:0] !== actual_data) begin
            $fatal(1, "FAIL: [REQ_PARITY] Data mismatch. Expected %02h, got %02h", actual_data, RD[7:0]);
        end
        
        // Check error bit
        if (expected_parity_error) begin
            if (RD[8] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PARITY] Expected parity error not detected");
            end
        end else begin
            if (RD[8] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PARITY] Unexpected parity error detected");
            end
        end
        
        // Check RxError output
        if (expected_parity_error) begin
            if (RxError !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PARITY] RxError not asserted for parity error");
            end
        end else begin
            if (RxError !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PARITY] RxError asserted without parity error");
            end
        end
        
        // Wait for return to idle
        wait (RxIdle == 1);
        @(posedge Clk);
        #1;
        
        test_count++;
    endtask
    
    // Test 1: Parity disabled
    task test_parity_disabled();
        // Test with 8-bit data, no parity
        send_frame(1, 0, 2'b00, 0, 8'hA5, 0);
        send_frame(1, 0, 2'b01, 0, 8'h5A, 0);
        send_frame(1, 0, 2'b10, 0, 8'hFF, 0);
        send_frame(1, 0, 2'b11, 0, 8'h00, 0);
        
        // Test with 7-bit data, no parity
        send_frame(0, 0, 2'b00, 0, 8'h2A, 0);
        send_frame(0, 0, 2'b01, 0, 8'h55, 0);
    endtask
    
    // Test 2: Odd parity mode
    task test_odd_mode();
        // Data with odd number of 1s (parity bit should be 0)
        send_frame(1, 1, 2'b00, 0, 8'h01, 0); // 1 one -> odd, parity=0
        send_frame(1, 1, 2'b00, 0, 8'h03, 0); // 2 ones -> even, parity=1
        send_frame(1, 1, 2'b00, 0, 8'hFF, 0); // 8 ones -> even, parity=1
        send_frame(1, 1, 2'b00, 0, 8'h00, 0); // 0 ones -> even, parity=1
        
        // 7-bit data
        send_frame(0, 1, 2'b00, 0, 8'h01, 0);
        send_frame(0, 1, 2'b00, 0, 8'h02, 0);
    endtask
    
    // Test 3: Even parity mode
    task test_even_mode();
        // Data with even number of 1s (parity bit should be 0)
        send_frame(1, 1, 2'b01, 0, 8'h00, 0); // 0 ones -> even, parity=0
        send_frame(1, 1, 2'b01, 0, 8'h03, 0); // 2 ones -> even, parity=0
        send_frame(1, 1, 2'b01, 0, 8'hFF, 0); // 8 ones -> even, parity=0
        send_frame(1, 1, 2'b01, 0, 8'h01, 0); // 1 one -> odd, parity=1
        
        // 7-bit data
        send_frame(0, 1, 2'b01, 0, 8'h00, 0);
        send_frame(0, 1, 2'b01, 0, 8'h01, 0);
    endtask
    
    // Test 4: Stick parity mode 0
    task test_stick_mode_zero();
        // Parity bit should always be 0
        send_frame(1, 1, 2'b10, 0, 8'h00, 0);
        send_frame(1, 1, 2'b10, 0, 8'hFF, 0);
        send_frame(1, 1, 2'b10, 0, 8'h55, 0);
        send_frame(1, 1, 2'b10, 0, 8'hAA, 0);
        
        // 7-bit data
        send_frame(0, 1, 2'b10, 0, 8'h00, 0);
        send_frame(0, 1, 2'b10, 0, 8'h7F, 0);
    endtask
    
    // Test 5: Stick parity mode 1
    task test_stick_mode_one();
        // Parity bit should always be 1
        send_frame(1, 1, 2'b11, 0, 8'h00, 0);
        send_frame(1, 1, 2'b11, 0, 8'hFF, 0);
        send_frame(1, 1, 2'b11, 0, 8'h55, 0);
        send_frame(1, 1, 2'b11, 0, 8'hAA, 0);
        
        // 7-bit data
        send_frame(0, 1, 2'b11, 0, 8'h00, 0);
        send_frame(0, 1, 2'b11, 0, 8'h7F, 0);
    endtask
    
    // Test 6: Parity errors
    task test_parity_errors();
        // Odd parity error
        send_frame(1, 1, 2'b00, 0, 8'h01, 1); // Should have parity=0, send 1
        send_frame(1, 1, 2'b00, 0, 8'h03, 1); // Should have parity=1, send 0
        
        // Even parity error
        send_frame(1, 1, 2'b01, 0, 8'h00, 1); // Should have parity=0, send 1
        send_frame(1, 1, 2'b01, 0, 8'h03, 1); // Should have parity=0, send 1
        
        // Stick 0 parity error
        send_frame(1, 1, 2'b10, 0, 8'h00, 1); // Should have parity=0, send 1
        send_frame(1, 1, 2'b10, 0, 8'hFF, 1); // Should have parity=0, send 1
        
        // Stick 1 parity error
        send_frame(1, 1, 2'b11, 0, 8'h00, 1); // Should have parity=1, send 0
        send_frame(1, 1, 2'b11, 0, 8'hFF, 1); // Should have parity=1, send 0
        
        // 7-bit data parity errors
        send_frame(0, 1, 2'b00, 0, 8'h01, 1);
        send_frame(0, 1, 2'b01, 0, 8'h00, 1);
    endtask
    
    // Test 7: Parity no error (already covered in modes, but add more)
    task test_parity_no_error();
        // Various combinations with correct parity
        send_frame(1, 1, 2'b00, 0, 8'h10, 0);
        send_frame(1, 1, 2'b01, 0, 8'h20, 0);
        send_frame(1, 1, 2'b10, 0, 8'h30, 0);
        send_frame(1, 1, 2'b11, 0, 8'h40, 0);
        
        // With 2 stop bits
        send_frame(1, 1, 2'b00, 1, 8'h50, 0);
        send_frame(1, 1, 2'b01, 1, 8'h60, 0);
        send_frame(1, 1, 2'b10, 1, 8'h70, 0);
        send_frame(1, 1, 2'b11, 1, 8'h80, 0);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        CE_16x = 0;
        RxD = 1;
        Len = 1;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Reset DUT
        reset_dut();
        
        // Enable clock enable
        CE_16x = 1;
        
        // Run all tests
        test_parity_disabled();
        test_odd_mode();
        test_even_mode();
        test_stick_mode_zero();
        test_stick_mode_one();
        test_parity_errors();
        test_parity_no_error();
        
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
