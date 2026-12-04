`timescale 1ns/1ps

module tb_REQ_06;
    // DUT interface signals
    logic clk;
    logic rst;
    logic [7:0] data;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Testbench control signals
    logic [7:0] read_data;
    logic [7:0] expected_data;
    logic [7:0] test_data;
    logic [7:0] received_data;
    logic [7:0] expected_received;
    
    // Internal monitoring signals
    logic [7:0] prescaller_cnt;
    logic [7:0] sck_cnt;
    logic [7:0] prescdemux;
    logic [7:0] prescallerint;
    logic [7:0] sckint;
    logic state;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // DUT instantiation
    spi_master #(
        .WORD_LEN(8),
        .PRESCALLER_SIZE(8)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );
    
    // Monitor internal signals (for verification purposes only)
    // These are not driving the DUT, just observing
    logic [7:0] dut_prescaller_cnt;
    logic [7:0] dut_sck_cnt;
    logic [7:0] dut_prescdemux;
    logic [7:0] dut_prescallerint;
    logic [7:0] dut_sckint;
    logic dut_state;
    
    // Hierarchical references to internal signals
    assign dut_prescaller_cnt = dut.prescaller_cnt;
    assign dut_sck_cnt = dut.sck_cnt;
    assign dut_prescdemux = dut.prescdemux;
    assign dut_prescallerint = dut.prescallerint;
    assign dut_sckint = dut.sckint;
    assign dut_state = dut.state;
    
    // Task to initialize all inputs
    task initialize_inputs();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            data = 8'h00;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            #20;
            rst = 0;
            #10;
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        begin
            @(negedge clk);
            data = write_val;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data = 8'hZZ;
        end
    endtask
    
    // Task to read data from DUT
    task read_data_from_dut();
        begin
            @(negedge clk);
            rd = 1;
            @(negedge clk);
            rd = 0;
        end
    endtask
    
    // Task to wait for busy state
    task wait_for_busy();
        begin
            // Wait for state to become busy
            wait(dut_state == 1'b1);
            #1;
        end
    endtask
    
    // Task to wait for idle state
    task wait_for_idle();
        begin
            // Wait for state to become idle
            wait(dut_state == 1'b0);
            #1;
        end
    endtask
    
    // Task to check prescaler counting behavior
    task check_prescaler_counting(input [2:0] presc_value);
        logic [7:0] expected_prescdemux;
        logic [7:0] expected_prescaler_cnt;
        logic [7:0] expected_sck_cnt;
        logic [7:0] prev_prescaler_cnt;
        logic [7:0] prev_sck_cnt;
        logic [7:0] max_count;
        integer i;
        begin
            // Calculate expected prescdemux value
            case (presc_value)
                3'b000: expected_prescdemux = 8'd1;
                3'b001: expected_prescdemux = 8'd2;
                3'b010: expected_prescdemux = 8'd4;
                3'b011: expected_prescdemux = 8'd8;
                3'b100: expected_prescdemux = 8'd16;
                3'b101: expected_prescdemux = 8'd32;
                3'b110: expected_prescdemux = 8'd64;
                3'b111: expected_prescdemux = 8'd128;
                default: expected_prescdemux = 8'd1;
            endcase
            
            // Check prescdemux value
            if (dut_prescdemux !== expected_prescdemux) begin
                $fatal(1, "FAIL: [REQ_06] prescdemux mismatch: expected %0d, got %0d", 
                       expected_prescdemux, dut_prescdemux);
            end
            
            // Wait for busy state
            wait_for_busy();
            
            // Sample initial counter values
            prev_prescaler_cnt = dut_prescaler_cnt;
            prev_sck_cnt = dut_sck_cnt;
            
            // Monitor counter behavior for several clock cycles
            for (i = 0; i < 20; i++) begin
                #10; // Wait one clock cycle
                
                // Check prescaler counter behavior
                if (dut_prescaler_cnt < expected_prescdemux - 1) begin
                    // Counter should increment
                    if (dut_prescaler_cnt !== prev_prescaler_cnt + 1) begin
                        $fatal(1, "FAIL: [REQ_06] prescaler counter should increment from %0d to %0d, got %0d",
                               prev_prescaler_cnt, prev_prescaler_cnt + 1, dut_prescaler_cnt);
                    end
                end
                else if (dut_prescaler_cnt == expected_prescdemux - 1) begin
                    // Counter should reset to 0 and sck counter should increment
                    if (dut_prescaler_cnt !== 0) begin
                        $fatal(1, "FAIL: [REQ_06] prescaler counter should reset to 0 when reaching %0d, got %0d",
                               expected_prescdemux - 1, dut_prescaler_cnt);
                    end
                    if (dut_sck_cnt !== prev_sck_cnt + 1) begin
                        $fatal(1, "FAIL: [REQ_06] sck counter should increment when prescaler resets, expected %0d, got %0d",
                               prev_sck_cnt + 1, dut_sck_cnt);
                    end
                end
                
                // Update previous values
                prev_prescaler_cnt = dut_prescaler_cnt;
                prev_sck_cnt = dut_sck_cnt;
            end
        end
    endtask
    
    // Task to check prescaler reached behavior
    task check_prescaler_reached(input [2:0] presc_value);
        logic [7:0] expected_prescdemux;
        logic [7:0] max_count;
        logic [7:0] observed_sck_increments;
        integer i;
        begin
            // Calculate expected prescdemux value
            case (presc_value)
                3'b000: expected_prescdemux = 8'd1;
                3'b001: expected_prescdemux = 8'd2;
                3'b010: expected_prescdemux = 8'd4;
                3'b011: expected_prescdemux = 8'd8;
                3'b100: expected_prescdemux = 8'd16;
                3'b101: expected_prescdemux = 8'd32;
                3'b110: expected_prescdemux = 8'd64;
                3'b111: expected_prescdemux = 8'd128;
                default: expected_prescdemux = 8'd1;
            endcase
            
            // Wait for busy state
            wait_for_busy();
            
            // Monitor for prescaler reaching its maximum value
            observed_sck_increments = 0;
            
            // Wait for at least one full prescaler cycle
            for (i = 0; i < 30; i++) begin
                #10;
                
                // Check if prescaler counter reached expected_prescdemux - 1
                if (dut_prescaler_cnt == expected_prescdemux - 1) begin
                    // Next cycle should reset and increment sck counter
                    #10;
                    if (dut_prescaler_cnt !== 0) begin
                        $fatal(1, "FAIL: [REQ_06] prescaler counter should reset after reaching %0d, got %0d",
                               expected_prescdemux - 1, dut_prescaler_cnt);
                    end
                    observed_sck_increments++;
                end
            end
            
            // Verify that sck counter incremented at least once
            if (observed_sck_increments == 0) begin
                $fatal(1, "FAIL: [REQ_06] sck counter never incremented during prescaler monitoring");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        initialize_inputs();
        
        // Test 1: Prescaler value 0 (divide by 1)
        $display("Testing prescaler = 0 (divide by 1)");
        prescaller = 3'b000;
        test_data = 8'hA5;
        write_data(test_data);
        check_prescaler_counting(3'b000);
        wait_for_idle();
        
        // Test 2: Prescaler value 1 (divide by 2)
        $display("Testing prescaler = 1 (divide by 2)");
        prescaller = 3'b001;
        test_data = 8'h5A;
        write_data(test_data);
        check_prescaler_counting(3'b001);
        wait_for_idle();
        
        // Test 3: Prescaler value 2 (divide by 4)
        $display("Testing prescaler = 2 (divide by 4)");
        prescaller = 3'b010;
        test_data = 8'hC3;
        write_data(test_data);
        check_prescaler_counting(3'b010);
        wait_for_idle();
        
        // Test 4: Prescaler value 3 (divide by 8)
        $display("Testing prescaler = 3 (divide by 8)");
        prescaller = 3'b011;
        test_data = 8'h3C;
        write_data(test_data);
        check_prescaler_counting(3'b011);
        wait_for_idle();
        
        // Test 5: Prescaler value 4 (divide by 16)
        $display("Testing prescaler = 4 (divide by 16)");
        prescaller = 3'b100;
        test_data = 8'hFF;
        write_data(test_data);
        check_prescaler_counting(3'b100);
        wait_for_idle();
        
        // Test 6: Prescaler value 5 (divide by 32)
        $display("Testing prescaler = 5 (divide by 32)");
        prescaller = 3'b101;
        test_data = 8'h00;
        write_data(test_data);
        check_prescaler_counting(3'b101);
        wait_for_idle();
        
        // Test 7: Prescaler value 6 (divide by 64)
        $display("Testing prescaler = 6 (divide by 64)");
        prescaller = 3'b110;
        test_data = 8'hAA;
        write_data(test_data);
        check_prescaler_counting(3'b110);
        wait_for_idle();
        
        // Test 8: Prescaler value 7 (divide by 128)
        $display("Testing prescaler = 7 (divide by 128)");
        prescaller = 3'b111;
        test_data = 8'h55;
        write_data(test_data);
        check_prescaler_counting(3'b111);
        wait_for_idle();
        
        // Test 9: Verify prescaler reached behavior for multiple prescaler values
        $display("Testing prescaler reached behavior");
        
        // Test with prescaler = 1 (divide by 2)
        prescaller = 3'b001;
        test_data = 8'h12;
        write_data(test_data);
        check_prescaler_reached(3'b001);
        wait_for_idle();
        
        // Test with prescaler = 2 (divide by 4)
        prescaller = 3'b010;
        test_data = 8'h34;
        write_data(test_data);
        check_prescaler_reached(3'b010);
        wait_for_idle();
        
        // Test with prescaler = 3 (divide by 8)
        prescaller = 3'b011;
        test_data = 8'h56;
        write_data(test_data);
        check_prescaler_reached(3'b011);
        wait_for_idle();
        
        // Test with prescaler = 4 (divide by 16)
        prescaller = 3'b100;
        test_data = 8'h78;
        write_data(test_data);
        check_prescaler_reached(3'b100);
        wait_for_idle();
        
        // Test with prescaler = 5 (divide by 32)
        prescaller = 3'b101;
        test_data = 8'h9A;
        write_data(test_data);
        check_prescaler_reached(3'b101);
        wait_for_idle();
        
        // Test with prescaler = 6 (divide by 64)
        prescaller = 3'b110;
        test_data = 8'hBC;
        write_data(test_data);
        check_prescaler_reached(3'b110);
        wait_for_idle();
        
        // Test with prescaler = 7 (divide by 128)
        prescaller = 3'b111;
        test_data = 8'hDE;
        write_data(test_data);
        check_prescaler_reached(3'b111);
        wait_for_idle();
        
        // Test with prescaler = 0 (divide by 1)
        prescaller = 3'b000;
        test_data = 8'hF0;
        write_data(test_data);
        check_prescaler_reached(3'b000);
        wait_for_idle();
        
        // All tests passed
        $display("PASS: [REQ_06]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_06] Testbench timeout - simulation did not complete");
    end
    
endmodule
