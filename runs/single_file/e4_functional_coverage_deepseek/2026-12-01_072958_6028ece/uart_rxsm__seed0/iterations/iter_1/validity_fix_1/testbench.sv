module tb_UART_RXSM;

    // DUT signals
    reg Rst;
    reg Clk;
    reg CE_16x;
    reg Len;
    reg NumStop;
    reg ParEn;
    reg [1:0] Par;
    reg RxD;
    wire [8:0] RD;
    wire WE_RHR;
    wire RxWait;
    wire RxIdle;
    wire RxStart;
    wire RxShift;
    wire RxParity;
    wire RxStop;
    wire RxError;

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

    // Testbench variables
    integer errors = 0;
    reg [8:0] expected_RD;
    reg expected_WE_RHR;
    reg [7:0] tx_data;
    reg tx_parity;
    reg [8:0] rx_frame;

    // Task: Reset DUT with proper settling time
    task reset_dut();
        begin
            Rst = 1;
            CE_16x = 1;
            RxD = 1;
            Len = 0;
            NumStop = 0;
            ParEn = 0;
            Par = 2'b00;
            repeat (4) @(posedge Clk);
            #1;
            Rst = 0;
            repeat (4) @(posedge Clk);
            #1;
            // Ensure idle state with RxD high
            repeat (16) @(posedge Clk);
            #1;
        end
    endtask

    // Task: Wait for state
    task wait_state(input [3:0] state);
        begin
            case (state)
                0: wait (RxIdle);
                1: wait (RxStart);
                2: wait (RxShift);
                3: wait (RxParity);
                4: wait (RxStop);
                5: wait (RxError);
            endcase
            #1;
        end
    endtask

    // Task: Send a UART frame with proper CE_16x timing
    task send_frame(
        input [7:0] data,
        input len_8bit,
        input num_stop,
        input par_en,
        input [1:0] par_type,
        input force_parity_error,
        input force_stop_error
    );
        integer i;
        reg parity_bit;
        reg [7:0] data_bits;
        reg [1:0] stop_bits;
        begin
            // Configure DUT
            Len = len_8bit;
            NumStop = num_stop;
            ParEn = par_en;
            Par = par_type;

            // Calculate parity
            if (par_en) begin
                case (par_type)
                    2'b00: parity_bit = ^data; // odd
                    2'b01: parity_bit = ~^data; // even
                    2'b10: parity_bit = 0; // stick 0
                    2'b11: parity_bit = 1; // stick 1
                endcase
                if (force_parity_error) parity_bit = ~parity_bit;
            end

            // Send start bit with CE_16x pulses
            RxD = 0;
            for (i = 0; i < 16; i++) begin
                @(posedge Clk);
                #1;
                CE_16x = 1;
                @(posedge Clk);
                #1;
                CE_16x = 0;
            end
            #1;

            // Send data bits (LSB first)
            data_bits = data;
            for (i = 0; i < (len_8bit ? 8 : 7); i++) begin
                RxD = data_bits[i];
                for (int j = 0; j < 16; j++) begin
                    @(posedge Clk);
                    #1;
                    CE_16x = 1;
                    @(posedge Clk);
                    #1;
                    CE_16x = 0;
                end
                #1;
            end

            // Send parity bit if enabled
            if (par_en) begin
                RxD = parity_bit;
                for (int j = 0; j < 16; j++) begin
                    @(posedge Clk);
                    #1;
                    CE_16x = 1;
                    @(posedge Clk);
                    #1;
                    CE_16x = 0;
                end
                #1;
            end

            // Send stop bits
            stop_bits = num_stop ? 2'b11 : 2'b1;
            if (force_stop_error) stop_bits = 2'b00;
            for (i = 0; i < (num_stop ? 2 : 1); i++) begin
                RxD = stop_bits[i];
                for (int j = 0; j < 16; j++) begin
                    @(posedge Clk);
                    #1;
                    CE_16x = 1;
                    @(posedge Clk);
                    #1;
                    CE_16x = 0;
                end
                #1;
            end

            // Return to idle
            RxD = 1;
            for (int j = 0; j < 16; j++) begin
                @(posedge Clk);
                #1;
                CE_16x = 1;
                @(posedge Clk);
                #1;
                CE_16x = 0;
            end
            #1;
        end
    endtask

    // Task: Check outputs
    task check_outputs(
        input [8:0] exp_RD,
        input exp_WE_RHR,
        input [3:0] test_id
    );
        begin
            if (RD !== exp_RD) begin
                $fatal(1, "[%0d] FAIL: RD mismatch. Expected %h, got %h", test_id, exp_RD, RD);
            end
            if (WE_RHR !== exp_WE_RHR) begin
                $fatal(1, "[%0d] FAIL: WE_RHR mismatch. Expected %b, got %b", test_id, exp_WE_RHR, WE_RHR);
            end
        end
    endtask

    // Test 1: Reset behavior [REQ_RESET]
    task test_reset();
        begin
            reset_dut();
            #1;
            if (RD !== 9'b0) $fatal(1, "[REQ_RESET] FAIL: RD not zero after reset");
            if (WE_RHR !== 0) $fatal(1, "[REQ_RESET] FAIL: WE_RHR not zero after reset");
            if (!RxIdle) $fatal(1, "[REQ_RESET] FAIL: Not idle after reset");
            if (!RxWait) $fatal(1, "[REQ_RESET] FAIL: Not waiting after reset");
            $display("[REQ_RESET] PASS: Reset behavior verified");
        end
    endtask

    // Test 2: Start bit detection [REQ_START_DETECTION]
    task test_start_detection();
        begin
            reset_dut();
            // Test idle high
            RxD = 1;
            repeat (10) @(posedge Clk);
            #1;
            if (!RxIdle) $fatal(1, "[REQ_START_DETECTION] FAIL: Not idle with RxD high");
            
            // Test start bit detection with proper CE_16x timing
            RxD = 0;
            for (int i = 0; i < 16; i++) begin
                @(posedge Clk);
                #1;
                CE_16x = 1;
                @(posedge Clk);
                #1;
                CE_16x = 0;
            end
            #1;
            if (!RxStart) $fatal(1, "[REQ_START_DETECTION] FAIL: Start not detected");
            
            $display("[REQ_START_DETECTION] PASS: Start detection verified");
        end
    endtask

    // Test 3: Data reception 7-bit mode [REQ_DATA_RECEPTION]
    task test_data_7bit();
        reg [7:0] test_data;
        begin
            reset_dut();
            test_data = 8'b01010101;
            send_frame(test_data, 0, 0, 0, 2'b00, 0, 0);
            #1;
            expected_RD = {1'b0, test_data[6:0]};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 3);
            $display("[REQ_DATA_RECEPTION] PASS: 7-bit data reception verified");
        end
    endtask

    // Test 4: Data reception 8-bit mode [REQ_DATA_RECEPTION]
    task test_data_8bit();
        reg [7:0] test_data;
        begin
            reset_dut();
            test_data = 8'b10101010;
            send_frame(test_data, 1, 0, 0, 2'b00, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 4);
            $display("[REQ_DATA_RECEPTION] PASS: 8-bit data reception verified");
        end
    endtask

    // Test 5: Parity modes [REQ_PARITY]
    task test_parity();
        reg [7:0] test_data;
        begin
            // Test odd parity
            reset_dut();
            test_data = 8'b10101010;
            send_frame(test_data, 1, 0, 1, 2'b00, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 5);
            
            // Test even parity
            reset_dut();
            test_data = 8'b01010101;
            send_frame(test_data, 1, 0, 1, 2'b01, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 6);
            
            // Test stick parity 0
            reset_dut();
            test_data = 8'b11001100;
            send_frame(test_data, 1, 0, 1, 2'b10, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 7);
            
            // Test stick parity 1
            reset_dut();
            test_data = 8'b00110011;
            send_frame(test_data, 1, 0, 1, 2'b11, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 8);
            
            // Test parity error
            reset_dut();
            test_data = 8'b10101010;
            send_frame(test_data, 1, 0, 1, 2'b00, 1, 0);
            #1;
            if (!RxError) $fatal(1, "[REQ_PARITY] FAIL: Parity error not detected");
            if (WE_RHR !== 0) $fatal(1, "[REQ_PARITY] FAIL: WE_RHR should be 0 on error");
            
            $display("[REQ_PARITY] PASS: All parity modes verified");
        end
    endtask

    // Test 6: Stop bits [REQ_STOP_BITS]
    task test_stop_bits();
        reg [7:0] test_data;
        begin
            // Test 1 stop bit
            reset_dut();
            test_data = 8'b11110000;
            send_frame(test_data, 1, 0, 0, 2'b00, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 9);
            
            // Test 2 stop bits
            reset_dut();
            test_data = 8'b00001111;
            send_frame(test_data, 1, 1, 0, 2'b00, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 10);
            
            // Test framing error
            reset_dut();
            test_data = 8'b10101010;
            send_frame(test_data, 1, 0, 0, 2'b00, 0, 1);
            #1;
            if (!RxError) $fatal(1, "[REQ_STOP_BITS] FAIL: Framing error not detected");
            if (WE_RHR !== 0) $fatal(1, "[REQ_STOP_BITS] FAIL: WE_RHR should be 0 on framing error");
            
            $display("[REQ_STOP_BITS] PASS: Stop bit modes verified");
        end
    endtask

    // Test 7: Error recovery [REQ_ERROR_RECOVERY]
    task test_error_recovery();
        reg [7:0] test_data;
        begin
            // Induce parity error then recover
            reset_dut();
            test_data = 8'b10101010;
            send_frame(test_data, 1, 0, 1, 2'b00, 1, 0);
            #1;
            if (!RxError) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Error not detected");
            
            // Wait for recovery
            repeat (20) @(posedge Clk);
            #1;
            if (!RxIdle) $fatal(1, "[REQ_ERROR_RECOVERY] FAIL: Not recovered to idle");
            
            // Send valid frame after error
            test_data = 8'b01010101;
            send_frame(test_data, 1, 0, 0, 2'b00, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 11);
            
            $display("[REQ_ERROR_RECOVERY] PASS: Error recovery verified");
        end
    endtask

    // Test 8: Output enable/disable [REQ_RECEIVE_OUTPUT]
    task test_output_control();
        reg [7:0] test_data;
        begin
            // Test output disabled (no CE_16x)
            reset_dut();
            CE_16x = 0;
            test_data = 8'b11001100;
            send_frame(test_data, 1, 0, 0, 2'b00, 0, 0);
            #1;
            if (WE_RHR !== 0) $fatal(1, "[REQ_RECEIVE_OUTPUT] FAIL: WE_RHR should be 0 without CE_16x");
            
            // Test output enabled
            CE_16x = 1;
            reset_dut();
            test_data = 8'b00110011;
            send_frame(test_data, 1, 0, 0, 2'b00, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 12);
            
            $display("[REQ_RECEIVE_OUTPUT] PASS: Output control verified");
        end
    endtask

    // Test 9: Receive timing [REQ_RECEIVE_TIMING]
    task test_receive_timing();
        reg [7:0] test_data;
        begin
            // Test with CE_16x enabled
            reset_dut();
            CE_16x = 1;
            test_data = 8'b10101010;
            send_frame(test_data, 1, 0, 0, 2'b00, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 13);
            
            // Test with CE_16x disabled (should not receive)
            reset_dut();
            CE_16x = 0;
            test_data = 8'b01010101;
            send_frame(test_data, 1, 0, 0, 2'b00, 0, 0);
            #1;
            if (WE_RHR !== 0) $fatal(1, "[REQ_RECEIVE_TIMING] FAIL: Received data without CE_16x");
            
            $display("[REQ_RECEIVE_TIMING] PASS: Timing control verified");
        end
    endtask

    // Test 10: Valid output values [REQ_RECEIVE_OUTPUT]
    task test_valid_outputs();
        reg [7:0] test_data;
        begin
            // Test zero data
            reset_dut();
            test_data = 8'b00000000;
            send_frame(test_data, 1, 0, 0, 2'b00, 0, 0);
            #1;
            expected_RD = 9'b0;
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 14);
            
            // Test nonzero data
            reset_dut();
            test_data = 8'b11111111;
            send_frame(test_data, 1, 0, 0, 2'b00, 0, 0);
            #1;
            expected_RD = {1'b0, test_data};
            expected_WE_RHR = 1;
            check_outputs(expected_RD, expected_WE_RHR, 15);
            
            $display("[REQ_RECEIVE_OUTPUT] PASS: Valid output values verified");
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 0;
        CE_16x = 1;
        RxD = 1;
        Len = 0;
        NumStop = 0;
        ParEn = 0;
        Par = 2'b00;
        
        // Run all tests
        test_reset();
        test_start_detection();
        test_data_7bit();
        test_data_8bit();
        test_parity();
        test_stop_bits();
        test_error_recovery();
        test_output_control();
        test_receive_timing();
        test_valid_outputs();
        
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
