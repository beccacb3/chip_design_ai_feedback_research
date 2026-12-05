`timescale 1ns/1ps

module tb_REQ_RECEIVE_OUTPUT;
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
    
    // Task to reset DUT and wait for idle state
    task reset_dut;
        begin
            Rst = 1;
            CE_16x = 0;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            RxD = 1;
            repeat(4) @(negedge Clk);
            Rst = 0;
            CE_16x = 1;
            // Wait for DUT to reach idle state
            wait(RxIdle === 1);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Task to wait for WE_RHR with timeout
    task wait_for_we_rhr;
        input expected_value;
        integer timeout_count;
        begin
            timeout_count = 0;
            while (WE_RHR !== expected_value && timeout_count < 200) begin
                @(negedge Clk);
                timeout_count = timeout_count + 1;
            end
            if (timeout_count >= 200) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Timeout waiting for WE_RHR = %0d", expected_value);
            end
        end
    endtask
    
    // Task to send a UART frame
    task send_frame;
        input [7:0] data;
        input len_bit;
        input parity_en;
        input [1:0] parity_type;
        input stop_bits;
        input [8:0] expected_rd;
        input expected_we;
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        integer num_data_bits;
        integer num_stop_bits;
        begin
            num_data_bits = len_bit ? 8 : 7;
            num_stop_bits = stop_bits ? 2 : 1;
            data_bits = data & (len_bit ? 8'hFF : 8'h7F);
            
            // Calculate parity if enabled
            if (parity_en) begin
                case (parity_type)
                    2'b00: parity_bit = ^data_bits; // odd
                    2'b01: parity_bit = ~(^data_bits); // even
                    2'b10: parity_bit = 1; // stick high
                    2'b11: parity_bit = 0; // stick low
                endcase
            end else begin
                parity_bit = 0;
            end
            
            // Wait for idle state
            wait(RxIdle === 1);
            @(posedge Clk);
            #1;
            
            // Send start bit
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Send data bits LSB first
            for (i = 0; i < num_data_bits; i = i + 1) begin
                RxD = data_bits[i];
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send parity bit if enabled
            if (parity_en) begin
                RxD = parity_bit;
                repeat(16) @(posedge Clk);
                #1;
            end
            
            // Send stop bits
            RxD = 1;
            repeat(16 * num_stop_bits) @(posedge Clk);
            #1;
            
            // Wait for WE_RHR to assert/deassert
            wait_for_we_rhr(expected_we);
            
            // Sample outputs after settling
            @(negedge Clk);
            #1;
            test_count = test_count + 1;
            
            if (WE_RHR !== expected_we) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR mismatch: expected %0d, got %0d", expected_we, WE_RHR);
            end
            
            if (expected_we && (RD !== expected_rd)) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD mismatch: expected %0h, got %0h", expected_rd, RD);
            end
            
            // Wait for WE_RHR to deassert
            if (expected_we) begin
                wait_for_we_rhr(0);
                @(negedge Clk);
                #1;
                if (WE_RHR !== 0) begin
                    $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR not deasserted after frame");
                end
            end
        end
    endtask
    
    // Test 1: output_enabled - normal reception with data output
    task test_output_enabled;
        begin
            $display("Test: output_enabled");
            reset_dut;
            send_frame(8'h55, 1'b1, 1'b0, 2'b00, 1'b0, 9'h155, 1'b1);
        end
    endtask
    
    // Test 2: output_disabled - no data output when WE_RHR not asserted
    task test_output_disabled;
        begin
            $display("Test: output_disabled");
            reset_dut;
            // Send frame with framing error
            @(posedge Clk);
            #1;
            RxD = 0; // start bit
            repeat(16) @(posedge Clk);
            #1;
            // Send 8 data bits
            for (integer i = 0; i < 8; i = i + 1) begin
                RxD = 1;
                repeat(16) @(posedge Clk);
                #1;
            end
            // Send stop bit as 0 (framing error)
            RxD = 0;
            repeat(16) @(posedge Clk);
            #1;
            
            // Wait for frame processing to complete
            wait_for_we_rhr(0);
            @(negedge Clk);
            #1;
            test_count = test_count + 1;
            if (WE_RHR !== 0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be 0 on framing error");
            end
            if (RD !== 9'h000) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD should be 0 when no valid data");
            end
        end
    endtask
    
    // Test 3: valid_output_zero - data output of all zeros
    task test_valid_output_zero;
        begin
            $display("Test: valid_output_zero");
            reset_dut;
            send_frame(8'h00, 1'b1, 1'b0, 2'b00, 1'b0, 9'h000, 1'b1);
        end
    endtask
    
    // Test 4: valid_output_nonzero - data output of non-zero value
    task test_valid_output_nonzero;
        begin
            $display("Test: valid_output_nonzero");
            reset_dut;
            send_frame(8'hA5, 1'b1, 1'b0, 2'b00, 1'b0, 9'h0A5, 1'b1);
        end
    endtask
    
    // Test 5: error_output_enabled - error bit set in RD
    task test_error_output_enabled;
        begin
            $display("Test: error_output_enabled");
            reset_dut;
            // Configure parity enabled, even parity
            Len = 1;
            NumStop = 0;
            ParEn = 1;
            Par = 2'b01; // even parity
            @(posedge Clk);
            #1;
            
            // Send frame with wrong parity
            RxD = 0; // start bit
            repeat(16) @(posedge Clk);
            #1;
            // Send data 0x55 (odd number of 1s)
            for (integer i = 0; i < 8; i = i + 1) begin
                RxD = (8'h55 >> i) & 1;
                repeat(16) @(posedge Clk);
                #1;
            end
            // Send parity bit (should be 0 for even parity, send 1 to cause error)
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            // Send stop bit
            RxD = 1;
            repeat(16) @(posedge Clk);
            #1;
            
            // Wait for WE_RHR to assert
            wait_for_we_rhr(1);
            @(negedge Clk);
            #1;
            test_count = test_count + 1;
            
            // Check that WE_RHR is asserted and RD has error bit set
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be 1 even with parity error");
            end
            // RD[8] should be 1 for parity error
            if (RD[8] !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Error bit should be set in RD");
            end
            // Data bits should still be received
            if (RD[7:0] !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Data bits mismatch in error case");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 1;
        CE_16x = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        RxD = 1;
        
        // Wait for reset
        #100;
        Rst = 0;
        #100;
        
        // Run tests
        test_output_enabled;
        test_output_disabled;
        test_valid_output_zero;
        test_valid_output_nonzero;
        test_error_output_enabled;
        
        // All tests passed
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] Testbench timeout");
    end

endmodule
