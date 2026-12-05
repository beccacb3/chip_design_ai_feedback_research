`timescale 1ns/1ps

module tb_REQ_06;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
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
    logic [7:0] data_drive;
    logic data_enable;
    logic [7:0] read_data;
    logic [7:0] expected_data;
    logic [7:0] test_data;
    logic [7:0] received_data;
    logic [7:0] expected_received;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Bidirectional data port handling
    assign data = data_enable ? data_drive : 8'hZZ;
    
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
    
    // Task to initialize all inputs
    task initialize_inputs();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            data_drive = 8'h00;
            data_enable = 0;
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
            data_drive = write_val;
            data_enable = 1;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_enable = 0;
            data_drive = 8'h00;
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
    
    // Task to wait for busy state (ss low indicates busy)
    task wait_for_busy();
        begin
            // Wait for ss to go low (busy state)
            wait(ss == 1'b0);
            #1;
        end
    endtask
    
    // Task to wait for idle state (ss high indicates idle)
    task wait_for_idle();
        begin
            // Wait for ss to go high (idle state)
            wait(ss == 1'b1);
            #1;
        end
    endtask
    
    // Task to count sck edges and verify prescaler behavior
    task check_prescaler_counting(input [2:0] presc_value);
        logic [7:0] expected_prescdemux;
        logic [7:0] expected_sck_period;
        integer sck_edges;
        integer i;
        logic prev_sck;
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
            
            // Expected sck period in clock cycles (2 * prescdemux for full period)
            expected_sck_period = expected_prescdemux * 2;
            
            // Wait for busy state
            wait_for_busy();
            
            // Count sck edges for a known number of clock cycles
            sck_edges = 0;
            prev_sck = sck;
            
            // Monitor for 20 clock cycles (200ns)
            for (i = 0; i < 20; i++) begin
                #10; // Wait one clock cycle
                
                // Count sck edges
                if (sck !== prev_sck) begin
                    sck_edges++;
                    prev_sck = sck;
                end
            end
            
            // Verify sck toggles at expected rate
            // For prescdemux = 1, sck should toggle every clock cycle (20 edges in 20 cycles)
            // For prescdemux = 2, sck should toggle every 2 clock cycles (10 edges in 20 cycles)
            // etc.
            if (sck_edges < 2) begin
                $fatal(1, "FAIL: [REQ_06] sck not toggling during busy state for prescaler %0d", presc_value);
            end
            
            // Verify sck period matches expected prescaler value
            // Count clock cycles between sck edges
            begin
                integer cycle_count;
                integer edge_count;
                logic sck_sample;
                cycle_count = 0;
                edge_count = 0;
                sck_sample = sck;
                
                // Wait for first sck edge
                while (sck === sck_sample) begin
                    @(posedge clk);
                    cycle_count++;
                    if (cycle_count > 200) begin
                        $fatal(1, "FAIL: [REQ_06] sck not toggling for prescaler %0d", presc_value);
                    end
                end
                
                // Count cycles between edges
                sck_sample = sck;
                cycle_count = 0;
                while (sck === sck_sample) begin
                    @(posedge clk);
                    cycle_count++;
                    if (cycle_count > 200) begin
                        $fatal(1, "FAIL: [REQ_06] sck not toggling for prescaler %0d", presc_value);
                    end
                end
                
                // Verify cycle count matches expected prescaler period
                if (cycle_count !== expected_prescdemux) begin
                    $fatal(1, "FAIL: [REQ_06] sck period mismatch for prescaler %0d: expected %0d cycles, got %0d",
                           presc_value, expected_prescdemux, cycle_count);
                end
            end
        end
    endtask
    
    // Task to check prescaler reached behavior
    task check_prescaler_reached(input [2:0] presc_value);
        logic [7:0] expected_prescdemux;
        integer sck_edges;
        integer i;
        logic prev_sck;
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
            
            // Count sck edges during busy state
            sck_edges = 0;
            prev_sck = sck;
            
            // Monitor for 30 clock cycles (300ns)
            for (i = 0; i < 30; i++) begin
                #10;
                
                // Count sck edges
                if (sck !== prev_sck) begin
                    sck_edges++;
                    prev_sck = sck;
                end
            end
            
            // Verify sck toggles at expected rate
            // For prescdemux = 1, expect ~30 edges in 30 cycles
            // For prescdemux = 2, expect ~15 edges in 30 cycles
            // etc.
            if (sck_edges < 2) begin
                $fatal(1, "FAIL: [REQ_06] sck not toggling during busy state for prescaler %0d", presc_value);
            end
            
            // Verify sck period matches expected prescaler value
            begin
                integer cycle_count;
                logic sck_sample;
                cycle_count = 0;
                sck_sample = sck;
                
                // Wait for first sck edge
                while (sck === sck_sample) begin
                    @(posedge clk);
                    cycle_count++;
                    if (cycle_count > 200) begin
                        $fatal(1, "FAIL: [REQ_06] sck not toggling for prescaler %0d", presc_value);
                    end
                end
                
                // Count cycles between edges
                sck_sample = sck;
                cycle_count = 0;
                while (sck === sck_sample) begin
                    @(posedge clk);
                    cycle_count++;
                    if (cycle_count > 200) begin
                        $fatal(1, "FAIL: [REQ_06] sck not toggling for prescaler %0d", presc_value);
                    end
                end
                
                // Verify cycle count matches expected prescaler period
                if (cycle_count !== expected_prescdemux) begin
                    $fatal(1, "FAIL: [REQ_06] sck period mismatch for prescaler %0d: expected %0d cycles, got %0d",
                           presc_value, expected_prescdemux, cycle_count);
                end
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
