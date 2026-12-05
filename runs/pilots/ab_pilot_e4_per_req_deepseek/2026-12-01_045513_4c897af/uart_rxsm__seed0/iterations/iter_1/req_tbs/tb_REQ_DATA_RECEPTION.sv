module tb_REQ_DATA_RECEPTION;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
    reg [1:0] Par;
    reg RxD;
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
    
    // Task to generate one CE_16x pulse
    task pulse_ce;
        begin
            @(negedge Clk);
            CE_16x = 1;
            @(posedge Clk);
            #1;
            CE_16x = 0;
        end
    endtask
    
    // Task to send one UART frame
    // data: data to send (7 or 8 bits)
    // len: 0 for 7-bit, 1 for 8-bit
    task send_frame;
        input [7:0] data;
        input len;
        integer i;
        reg [7:0] expected_data;
        integer timeout_count;
        begin
            // Wait for idle state with timeout
            timeout_count = 0;
            while (RxIdle !== 1) begin
                @(posedge Clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 1000) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for RxIdle");
                end
            end
            #1;
            
            // Send start bit (falling edge)
            RxD = 0;
            // Wait for start bit detection
            timeout_count = 0;
            while (RxStart !== 1) begin
                pulse_ce;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for RxStart");
                end
            end
            
            // Send data bits LSB first
            for (i = 0; i < (len ? 8 : 7); i = i + 1) begin
                RxD = data[i];
                // Wait for shift state
                timeout_count = 0;
                while (RxShift !== 1) begin
                    pulse_ce;
                    timeout_count = timeout_count + 1;
                    if (timeout_count > 100) begin
                        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for RxShift");
                    end
                end
                // Advance through the bit
                repeat(15) pulse_ce;
            end
            
            // Send stop bit(s)
            RxD = 1;
            // Wait for stop state
            timeout_count = 0;
            while (RxStop !== 1) begin
                pulse_ce;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for RxStop");
                end
            end
            // Complete the stop bit
            repeat(15) pulse_ce;
            
            if (NumStop) begin
                // Second stop bit
                repeat(16) pulse_ce;
            end
            
            // Wait for WE_RHR to assert with timeout
            timeout_count = 0;
            while (WE_RHR !== 1) begin
                pulse_ce;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for WE_RHR");
                end
            end
            #1;
            
            // Check received data
            expected_data = len ? data : (data & 7'h7F);
            if (RD[7:0] !== expected_data) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Data mismatch: expected %02h, got %02h", expected_data, RD[7:0]);
            end
            
            // Check RD[8] (error bit) should be 0 for valid frame
            if (RD[8] !== 0) begin
                $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Error bit set for valid frame");
            end
            
            // Wait for WE_RHR to deassert with timeout
            timeout_count = 0;
            while (WE_RHR !== 0) begin
                pulse_ce;
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] Timeout waiting for WE_RHR deassert");
                end
            end
            #1;
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test scenarios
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
        reset_dut;
        
        // Test length_zero: 7-bit mode
        $display("Testing 7-bit mode (length_zero)");
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        
        // Test receive_zero: all zeros
        send_frame(8'h00, 0);
        
        // Test receive_one: all ones
        send_frame(8'h7F, 0);
        
        // Test last_bit_seven: last bit (bit 6) set
        send_frame(8'h40, 0);
        
        // Test length_one: 8-bit mode
        $display("Testing 8-bit mode (length_one)");
        Len = 1;
        
        // Test receive_zero: all zeros
        send_frame(8'h00, 1);
        
        // Test receive_one: all ones
        send_frame(8'hFF, 1);
        
        // Test last_bit_eight: last bit (bit 7) set
        send_frame(8'h80, 1);
        
        // Test with two stop bits
        $display("Testing with two stop bits");
        NumStop = 1;
        Len = 0;
        send_frame(8'h55, 0);
        Len = 1;
        send_frame(8'hAA, 1);
        
        // All tests passed
        $display("PASS: [REQ_DATA_RECEPTION]");
        $finish;
    end
    
endmodule
