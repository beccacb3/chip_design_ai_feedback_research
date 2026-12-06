module tb_REQ_RECEIVE_TIMING;
    // DUT signals
    reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
    reg [1:0] Par;
    wire [8:0] RD;
    wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
    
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
    
    // Clock generation (100MHz)
    always #5 Clk = ~Clk;
    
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
    
    // Task to wait for idle state
    task wait_idle;
        begin
            wait(RxIdle == 1);
            #1;
        end
    endtask
    
    // Task to send one CE_16x pulse
    task send_ce;
        begin
            @(posedge Clk);
            #1;
            CE_16x = 1;
            @(posedge Clk);
            #1;
            CE_16x = 0;
        end
    endtask
    
    // Task to send a complete UART frame
    // data: 7 or 8 bits based on Len
    // parity_en: enable parity
    // parity_type: 00=odd, 01=even, 10/11=stick
    // stop_bits: 0=1 stop, 1=2 stops
    task send_frame;
        input [7:0] data;
        input parity_en;
        input [1:0] parity_type;
        input stop_bits;
        input data_len;
        integer i;
        reg parity_bit;
        reg [7:0] temp_data;
        begin
            // Start bit
            RxD = 0;
            send_ce();
            
            // Data bits (LSB first)
            temp_data = data;
            for (i = 0; i < (data_len ? 8 : 7); i = i + 1) begin
                RxD = temp_data[i];
                send_ce();
            end
            
            // Parity bit if enabled
            if (parity_en) begin
                // Calculate parity
                parity_bit = ^temp_data[6:0]; // XOR of data bits
                if (data_len) parity_bit = ^temp_data[7:0];
                
                // Adjust for parity type
                case (parity_type)
                    2'b00: parity_bit = ~parity_bit; // odd
                    2'b01: parity_bit = parity_bit;  // even
                    2'b10: parity_bit = 0;           // stick 0
                    2'b11: parity_bit = 1;           // stick 1
                endcase
                RxD = parity_bit;
                send_ce();
            end
            
            // Stop bits
            RxD = 1;
            send_ce();
            if (stop_bits) send_ce();
        end
    endtask
    
    // Test 1: Sampling enabled - verify FSM advances with CE_16x
    task test_sampling_enabled;
        begin
            $display("Test: sampling_enabled");
            reset_dut();
            wait_idle();
            
            // Start a frame with CE_16x enabled
            RxD = 0;
            send_ce();
            #1;
            
            // Check that we left idle state
            if (RxIdle !== 0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not leave idle after start bit with CE_16x");
            end
            if (RxStart !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart not asserted after start bit detection");
            end
            
            // Continue with data bits
            RxD = 1; // First data bit
            send_ce();
            #1;
            
            // Check we're in shift state
            if (RxShift !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not in shift state after data bit with CE_16x");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: Sampling disabled - verify FSM does not advance without CE_16x
    task test_sampling_disabled;
        begin
            $display("Test: sampling_disabled");
            reset_dut();
            wait_idle();
            
            // Try to start frame without CE_16x
            RxD = 0;
            @(posedge Clk);
            #1;
            
            // FSM should remain idle
            if (RxIdle !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced without CE_16x");
            end
            
            // Now enable CE_16x and verify start
            send_ce();
            #1;
            if (RxStart !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM did not start with CE_16x enabled");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: Terminal count - verify bit counter reaches terminal count
    task test_terminal_count;
        begin
            $display("Test: terminal_count");
            reset_dut();
            wait_idle();
            
            // Send complete 7-bit frame with no parity, 1 stop bit
            send_frame(8'h55, 0, 2'b00, 0, 0);
            #1;
            
            // Check WE_RHR asserted (frame complete)
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after complete frame");
            end
            
            // Check received data
            if (RD[7:0] !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect received data: expected 0x55, got 0x%02x", RD[7:0]);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: FSM enabled - verify FSM transitions through all states
    task test_fsm_enabled;
        begin
            $display("Test: fsm_enabled");
            reset_dut();
            wait_idle();
            
            // Send 8-bit frame with even parity, 2 stop bits
            send_frame(8'hA5, 1, 2'b01, 1, 1);
            #1;
            
            // Check WE_RHR asserted
            if (WE_RHR !== 1) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for 8-bit frame with parity");
            end
            
            // Check received data
            if (RD[7:0] !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Incorrect received data: expected 0xA5, got 0x%02x", RD[7:0]);
            end
            
            // Check error bit not set
            if (RD[8] !== 0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set for valid frame");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: Verify FSM stays in state without CE_16x
    task test_fsm_stays;
        begin
            $display("Test: fsm_stays");
            reset_dut();
            wait_idle();
            
            // Start frame
            RxD = 0;
            send_ce();
            #1;
            
            // Record state
            reg start_state;
            start_state = RxStart;
            
            // Wait several clocks without CE_16x
            repeat (5) @(posedge Clk);
            #1;
            
            // State should not change
            if (RxStart !== start_state) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM state changed without CE_16x");
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: Verify bit counter increments with CE_16x
    task test_bit_counter;
        begin
            $display("Test: bit_counter");
            reset_dut();
            wait_idle();
            
            // Start frame and send multiple data bits
            RxD = 0;
            send_ce();
            #1;
            
            // Send 8 data bits
            RxD = 1;
            repeat (8) send_ce();
            #1;
            
            // Should be in parity or stop state
            if (RxShift !== 0) begin
                $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not past shift state after 8 data bits");
            end
            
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
        
        // Run tests
        test_sampling_enabled();
        test_sampling_disabled();
        test_terminal_count();
        test_fsm_enabled();
        test_fsm_stays();
        test_bit_counter();
        
        // All tests passed
        $display("PASS: [REQ_RECEIVE_TIMING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Simulation timeout");
    end
    
endmodule
