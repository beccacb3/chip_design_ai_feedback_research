`timescale 1ns/1ps

module tb_REQ_RECEIVE_OUTPUT;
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
    
    // Task to send a UART frame
    task send_frame;
        input [7:0] data;
        input [1:0] parity_bits;
        input use_parity;
        input [1:0] stop_bits;
        input [1:0] parity_type;
        input data_len;
        input [8:0] expected_rd;
        input expected_we;
        input [7:0] test_name;
    begin
        integer i;
        // Reset state
        Rst = 1;
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
        
        // Configure
        Len = data_len;
        NumStop = stop_bits[0];
        ParEn = use_parity;
        Par = parity_type;
        
        // Wait for idle
        repeat(2) @(negedge Clk);
        
        // Send start bit (falling edge)
        RxD = 0;
        CE_16x = 1;
        @(negedge Clk);
        
        // Wait for start bit detection (16 cycles)
        repeat(16) @(negedge Clk);
        
        // Send data bits LSB first
        for (i = 0; i < (data_len ? 8 : 7); i++) begin
            RxD = data[i];
            repeat(16) @(negedge Clk);
        end
        
        // Send parity bit if enabled
        if (use_parity) begin
            RxD = parity_bits[0];
            repeat(16) @(negedge Clk);
        end
        
        // Send stop bits
        RxD = 1;
        repeat(16) @(negedge Clk);
        if (stop_bits[0]) begin
            repeat(16) @(negedge Clk);
        end
        
        // Check output
        @(negedge Clk);
        if (WE_RHR !== expected_we) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR mismatch in test %0d: expected %0b, got %0b", 
                   test_count, expected_we, WE_RHR);
        end
        
        if (expected_we && (RD !== expected_rd)) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD mismatch in test %0d: expected %09b, got %09b", 
                   test_count, expected_rd, RD);
        end
        
        test_count = test_count + 1;
    end
    endtask
    
    // Test 1: output_enabled - normal 8-bit data, no parity, 1 stop bit
    initial begin
        Clk = 0;
        Rst = 1;
        CE_16x = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Reset
        #(CLK_PERIOD*2);
        Rst = 0;
        #(CLK_PERIOD*2);
        
        // Test output_enabled: 8-bit data 0x55, no parity, 1 stop
        send_frame(8'h55, 2'b00, 0, 2'b01, 2'b00, 1, 9'h155, 1, 1);
        
        // Test output_disabled: should not have WE_RHR when no frame
        @(negedge Clk);
        if (WE_RHR !== 0) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be 0 when idle");
        end
        test_count = test_count + 1;
        
        // Test valid_output_zero: 8-bit data 0x00
        send_frame(8'h00, 2'b00, 0, 2'b01, 2'b00, 1, 9'h000, 1, 2);
        
        // Test valid_output_nonzero: 8-bit data 0xFF
        send_frame(8'hFF, 2'b00, 0, 2'b01, 2'b00, 1, 9'h1FF, 1, 3);
        
        // Test error_output_enabled: parity error should still output data with error bit
        // Send 8-bit data 0x55 with wrong parity (even parity expected, send odd)
        send_frame(8'h55, 2'b01, 1, 2'b01, 2'b01, 1, 9'h155, 1, 4);
        
        // Additional test: 7-bit data
        send_frame(8'h2A, 2'b00, 0, 2'b01, 2'b00, 0, 9'h12A, 1, 5);
        
        // Test with 2 stop bits
        send_frame(8'h33, 2'b00, 0, 2'b10, 2'b00, 1, 9'h133, 1, 6);
        
        // Test with even parity, correct parity
        send_frame(8'h55, 2'b00, 1, 2'b01, 2'b01, 1, 9'h155, 1, 7);
        
        // Test with odd parity, correct parity
        send_frame(8'h55, 2'b01, 1, 2'b01, 2'b00, 1, 9'h155, 1, 8);
        
        // Test with stick parity 0
        send_frame(8'h55, 2'b00, 1, 2'b01, 2'b10, 1, 9'h155, 1, 9);
        
        // Test with stick parity 1
        send_frame(8'h55, 2'b01, 1, 2'b01, 2'b11, 1, 9'h155, 1, 10);
        
        // Test framing error (stop bit = 0)
        // Send frame with wrong stop bit
        begin
            integer i;
            Rst = 1;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
            
            Len = 1;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            
            repeat(2) @(negedge Clk);
            
            // Start bit
            RxD = 0;
            CE_16x = 1;
            @(negedge Clk);
            repeat(16) @(negedge Clk);
            
            // Data 0x55
            for (i = 0; i < 8; i++) begin
                RxD = 8'h55[i];
                repeat(16) @(negedge Clk);
            end
            
            // Wrong stop bit (0 instead of 1)
            RxD = 0;
            repeat(16) @(negedge Clk);
            
            @(negedge Clk);
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be 1 even with framing error");
            end
            if (RD[8] !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Error bit should be set for framing error");
            end
            test_count = test_count + 1;
        end
        
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end
    
endmodule
