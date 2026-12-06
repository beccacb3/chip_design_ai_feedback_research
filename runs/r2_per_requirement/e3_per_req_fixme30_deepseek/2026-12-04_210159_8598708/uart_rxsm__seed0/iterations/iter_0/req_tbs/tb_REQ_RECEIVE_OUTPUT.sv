module tb_REQ_RECEIVE_OUTPUT;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR;
    wire RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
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
    
    // Task to send a UART frame
    // data: 7 or 8 bits data
    // parity: 0=none, 1=odd, 2=even, 3=stick0, 4=stick1
    // stop_bits: 1 or 2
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
    
    // Task to check output
    task check_output;
        input [8:0] expected_RD;
        input expected_WE;
        input [127:0] test_name;
        begin
            test_count = test_count + 1;
            #1;
            if (RD !== expected_RD) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] %0s: RD mismatch. Expected %h, got %h", 
                       test_name, expected_RD, RD);
            end
            if (WE_RHR !== expected_WE) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] %0s: WE_RHR mismatch. Expected %b, got %b", 
                       test_name, expected_WE, WE_RHR);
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
        CE_16x = 1;
        send_frame(8'h55, 0, 1, 1, 2'b00, 0); // 8 bits, no parity, 1 stop
        check_output({1'b0, 8'h55}, 1, "output_enabled_basic");
        
        // Test 2: output_disabled - check WE_RHR is 0 when not receiving
        reset_dut;
        CE_16x = 1;
        #100;
        check_output(9'h000, 0, "output_disabled_idle");
        
        // Test 3: valid_output_zero - data of all zeros
        reset_dut;
        CE_16x = 1;
        send_frame(8'h00, 0, 1, 1, 2'b00, 0);
        check_output({1'b0, 8'h00}, 1, "valid_output_zero");
        
        // Test 4: valid_output_nonzero - data of all ones
        reset_dut;
        CE_16x = 1;
        send_frame(8'hFF, 0, 1, 1, 2'b00, 0);
        check_output({1'b0, 8'hFF}, 1, "valid_output_nonzero");
        
        // Test 5: error_output_enabled - parity error should set error bit
        reset_dut;
        CE_16x = 1;
        // Send frame with wrong parity (even parity expected, send odd)
        send_frame(8'h55, 2, 1, 1, 2'b01, 1); // even parity, but send odd
        check_output({1'b1, 8'h55}, 1, "error_output_enabled");
        
        // Test 6: 7-bit data with output
        reset_dut;
        CE_16x = 1;
        send_frame(8'h2A, 0, 1, 0, 2'b00, 0); // 7 bits
        check_output({1'b0, 8'h2A}, 1, "output_7bit_data");
        
        // Test 7: Two stop bits with output
        reset_dut;
        CE_16x = 1;
        send_frame(8'hA5, 0, 2, 1, 2'b00, 0); // 2 stop bits
        check_output({1'b0, 8'hA5}, 1, "output_two_stop_bits");
        
        // Test 8: Stick parity 0 with output
        reset_dut;
        CE_16x = 1;
        send_frame(8'h33, 3, 1, 1, 2'b10, 1); // stick 0 parity
        check_output({1'b0, 8'h33}, 1, "output_stick0_parity");
        
        // Test 9: Stick parity 1 with output
        reset_dut;
        CE_16x = 1;
        send_frame(8'hCC, 4, 1, 1, 2'b11, 1); // stick 1 parity
        check_output({1'b0, 8'hCC}, 1, "output_stick1_parity");
        
        // Test 10: Framing error should set error bit
        reset_dut;
        CE_16x = 1;
        // Send frame with wrong stop bit (0 instead of 1)
        send_frame(8'h55, 0, 1, 1, 2'b00, 0);
        // Override stop bit to 0
        RxD = 0;
        repeat(16) @(posedge Clk);
        #1;
        check_output({1'b1, 8'h55}, 1, "error_output_framing");
        
        // Test 11: Check WE_RHR pulse duration
        reset_dut;
        CE_16x = 1;
        send_frame(8'h12, 0, 1, 1, 2'b00, 0);
        #1;
        if (WE_RHR !== 1) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be high after reception");
        end
        #20;
        if (WE_RHR !== 0) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR should be low after one clock");
        end
        
        // Test 12: Check RD holds value after WE_RHR goes low
        reset_dut;
        CE_16x = 1;
        send_frame(8'h78, 0, 1, 1, 2'b00, 0);
        #1;
        if (RD !== {1'b0, 8'h78}) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD should hold value");
        end
        #30;
        if (RD !== {1'b0, 8'h78}) begin
            $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD should maintain value after WE_RHR goes low");
        end
        
        $display("PASS: [REQ_RECEIVE_OUTPUT]");
        $finish;
    end
    
    // Monitor for unexpected errors
    always @(posedge Clk) begin
        if (RxError && !Rst) begin
            // Error flag is expected in some tests, don't fail here
        end
    end
    
endmodule
