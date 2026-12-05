`timescale 1ns/1ps

module tb_REQ_RECEIVE_OUTPUT;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
    // Testbench control
    integer errors = 0;
    reg [8:0] expected_RD;
    reg expected_WE;
    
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
    
    // Task to send a UART frame
    task send_frame;
        input [7:0] data;
        input [1:0] parity_type;
        input parity_enable;
        input [1:0] stop_bits;
        input data_len;
        input [8:0] expected_data;
        input expected_we;
        input [1:0] test_id;
        reg [7:0] temp_data;
        integer i;
        begin
            // Reset state
            @(negedge Clk);
            Rst = 1;
            CE_16x = 0;
            RxD = 1;
            @(negedge Clk);
            Rst = 0;
            
            // Wait for idle
            repeat(2) @(negedge Clk);
            
            // Configure
            Len = data_len;
            NumStop = stop_bits[0];
            ParEn = parity_enable;
            Par = parity_type;
            
            // Send start bit
            @(negedge Clk);
            RxD = 0;
            repeat(16) @(negedge Clk);
            
            // Send data bits
            temp_data = data;
            for (i = 0; i < (data_len ? 8 : 7); i++) begin
                @(negedge Clk);
                RxD = temp_data[i];
                repeat(16) @(negedge Clk);
            end
            
            // Send parity bit if enabled
            if (parity_enable) begin
                @(negedge Clk);
                case (parity_type)
                    2'b00: RxD = ^data;  // odd
                    2'b01: RxD = ~^data; // even
                    2'b10: RxD = 1;      // stick high
                    2'b11: RxD = 0;      // stick low
                endcase
                repeat(16) @(negedge Clk);
            end
            
            // Send stop bits
            @(negedge Clk);
            RxD = 1;
            repeat(16) @(negedge Clk);
            if (stop_bits[0]) begin
                repeat(16) @(negedge Clk);
            end
            
            // Sample output
            @(negedge Clk);
            expected_RD = expected_data;
            expected_WE = expected_we;
            
            // Check output
            if (RD !== expected_RD) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: RD mismatch. Expected %h, got %h", test_id, expected_RD, RD);
            end
            if (WE_RHR !== expected_WE) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test %0d: WE_RHR mismatch. Expected %b, got %b", test_id, expected_WE, WE_RHR);
            end
            
            // Wait for state to clear
            repeat(4) @(negedge Clk);
        end
    endtask
    
    // Test 1: output_enabled - normal reception with valid data
    initial begin
        // Initialize
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        #20;
        Rst = 0;
        #20;
        
        // Test 1: 7-bit data, no parity, 1 stop bit
        send_frame(8'h2A, 2'b00, 0, 2'b00, 0, 9'h02A, 1, 1);
        
        // Test 2: output_disabled - should not output when no valid frame
        @(negedge Clk);
        expected_RD = 9'h000;
        expected_WE = 0;
        if (WE_RHR !== 0) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test 2: WE_RHR should be 0 when idle");
        end
        
        // Test 3: valid_output_zero - data of all zeros
        send_frame(8'h00, 2'b00, 0, 2'b00, 0, 9'h000, 1, 3);
        
        // Test 4: valid_output_nonzero - data with all ones
        send_frame(8'h7F, 2'b00, 0, 2'b00, 0, 9'h07F, 1, 4);
        
        // Test 5: error_output_enabled - parity error should still output data with error bit
        send_frame(8'h55, 2'b00, 1, 2'b00, 0, 9'h155, 1, 5);
        
        // Test 6: 8-bit data with even parity
        send_frame(8'hA5, 2'b01, 1, 2'b00, 1, 9'h0A5, 1, 6);
        
        // Test 7: 8-bit data with odd parity
        send_frame(8'h5A, 2'b00, 1, 2'b00, 1, 9'h05A, 1, 7);
        
        // Test 8: 8-bit data with stick parity high
        send_frame(8'hC3, 2'b10, 1, 2'b00, 1, 9'h0C3, 1, 8);
        
        // Test 9: 8-bit data with stick parity low
        send_frame(8'h3C, 2'b11, 1, 2'b00, 1, 9'h03C, 1, 9);
        
        // Test 10: 7-bit data with two stop bits
        send_frame(8'h1B, 2'b00, 0, 2'b01, 0, 9'h01B, 1, 10);
        
        // Test 11: 8-bit data with two stop bits and parity
        send_frame(8'hE7, 2'b01, 1, 2'b01, 1, 9'h0E7, 1, 11);
        
        // Test 12: framing error - wrong stop bit
        // Send frame with stop bit = 0
        @(negedge Clk);
        Rst = 1;
        CE_16x = 0;
        RxD = 1;
        @(negedge Clk);
        Rst = 0;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Start bit
        @(negedge Clk);
        RxD = 0;
        repeat(16) @(negedge Clk);
        
        // Data bits (0x55)
        for (int i = 0; i < 7; i++) begin
            @(negedge Clk);
            RxD = 8'h55[i];
            repeat(16) @(negedge Clk);
        end
        
        // Stop bit = 0 (framing error)
        @(negedge Clk);
        RxD = 0;
        repeat(16) @(negedge Clk);
        
        // Check error output
        @(negedge Clk);
        if (RD !== 9'h155) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test 12: Framing error RD mismatch. Expected %h, got %h", 9'h155, RD);
        end
        if (WE_RHR !== 1) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test 12: Framing error WE_RHR mismatch");
        end
        
        // Test 13: output_disabled after reset
        @(negedge Clk);
        Rst = 1;
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
        if (WE_RHR !== 0) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Test 13: WE_RHR should be 0 after reset");
        end
        
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end
    
    // Monitor for unexpected errors
    always @(posedge Clk) begin
        if (RxError && WE_RHR) begin
            // Error is expected in some tests, just verify RD has error bit set
            if (!RD[8]) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Error bit not set in RD when RxError asserted");
            end
        end
    end
    
endmodule
