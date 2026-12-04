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
    logic [7:0] test_data;
    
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
    
    // Task to wait for busy state (ss low indicates busy)
    task wait_for_busy();
        begin
            wait(ss == 1'b0);
            #1;
        end
    endtask
    
    // Task to wait for idle state (ss high indicates idle)
    task wait_for_idle();
        begin
            wait(ss == 1'b1);
            #1;
        end
    endtask
    
    // Function to get expected prescaler demux value
    function automatic [7:0] get_prescdemux(input [2:0] presc_value);
        begin
            case (presc_value)
                3'b000: get_prescdemux = 8'd1;
                3'b001: get_prescdemux = 8'd2;
                3'b010: get_prescdemux = 8'd4;
                3'b011: get_prescdemux = 8'd8;
                3'b100: get_prescdemux = 8'd16;
                3'b101: get_prescdemux = 8'd32;
                3'b110: get_prescdemux = 8'd64;
                3'b111: get_prescdemux = 8'd128;
                default: get_prescdemux = 8'd1;
            endcase
        end
    endfunction
    
    // Task to verify SCK period for a given prescaler
    task check_sck_period(input [2:0] presc_value);
        logic [7:0] expected_prescdemux;
        integer cycle_count;
        logic sck_sample;
        integer timeout_count;
        begin
            expected_prescdemux = get_prescdemux(presc_value);
            
            // Wait for busy state
            wait_for_busy();
            
            // Wait for first SCK edge
            sck_sample = sck;
            cycle_count = 0;
            timeout_count = 0;
            while (sck === sck_sample) begin
                @(posedge clk);
                cycle_count++;
                timeout_count++;
                if (timeout_count > 200) begin
                    $fatal(1, "FAIL: [REQ_06] sck not toggling for prescaler %0d", presc_value);
                end
            end
            
            // Count cycles between SCK edges
            sck_sample = sck;
            cycle_count = 0;
            timeout_count = 0;
            while (sck === sck_sample) begin
                @(posedge clk);
                cycle_count++;
                timeout_count++;
                if (timeout_count > 200) begin
                    $fatal(1, "FAIL: [REQ_06] sck not toggling for prescaler %0d", presc_value);
                end
            end
            
            // Verify cycle count matches expected prescaler period
            // SCK period = 2 * prescdemux (one for high, one for low)
            if (cycle_count !== (expected_prescdemux * 2)) begin
                $fatal(1, "FAIL: [REQ_06] sck period mismatch for prescaler %0d: expected %0d cycles, got %0d",
                       presc_value, (expected_prescdemux * 2), cycle_count);
            end
        end
    endtask
    
    // Task to verify SCK toggling during busy state
    task check_sck_toggling(input [2:0] presc_value);
        integer sck_edges;
        integer i;
        logic prev_sck;
        begin
            // Wait for busy state
            wait_for_busy();
            
            // Count SCK edges for 20 clock cycles
            sck_edges = 0;
            prev_sck = sck;
            
            for (i = 0; i < 20; i++) begin
                #10; // Wait one clock cycle
                if (sck !== prev_sck) begin
                    sck_edges++;
                    prev_sck = sck;
                end
            end
            
            // Verify SCK toggles at least once
            if (sck_edges < 2) begin
                $fatal(1, "FAIL: [REQ_06] sck not toggling during busy state for prescaler %0d", presc_value);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        initialize_inputs();
        
        // Test all prescaler values
        // Test 1: Prescaler value 0 (divide by 1)
        $display("Testing prescaler = 0 (divide by 1)");
        prescaller = 3'b000;
        test_data = 8'hA5;
        write_data(test_data);
        check_sck_toggling(3'b000);
        check_sck_period(3'b000);
        wait_for_idle();
        
        // Test 2: Prescaler value 1 (divide by 2)
        $display("Testing prescaler = 1 (divide by 2)");
        prescaller = 3'b001;
        test_data = 8'h5A;
        write_data(test_data);
        check_sck_toggling(3'b001);
        check_sck_period(3'b001);
        wait_for_idle();
        
        // Test 3: Prescaler value 2 (divide by 4)
        $display("Testing prescaler = 2 (divide by 4)");
        prescaller = 3'b010;
        test_data = 8'hC3;
        write_data(test_data);
        check_sck_toggling(3'b010);
        check_sck_period(3'b010);
        wait_for_idle();
        
        // Test 4: Prescaler value 3 (divide by 8)
        $display("Testing prescaler = 3 (divide by 8)");
        prescaller = 3'b011;
        test_data = 8'h3C;
        write_data(test_data);
        check_sck_toggling(3'b011);
        check_sck_period(3'b011);
        wait_for_idle();
        
        // Test 5: Prescaler value 4 (divide by 16)
        $display("Testing prescaler = 4 (divide by 16)");
        prescaller = 3'b100;
        test_data = 8'hFF;
        write_data(test_data);
        check_sck_toggling(3'b100);
        check_sck_period(3'b100);
        wait_for_idle();
        
        // Test 6: Prescaler value 5 (divide by 32)
        $display("Testing prescaler = 5 (divide by 32)");
        prescaller = 3'b101;
        test_data = 8'h00;
        write_data(test_data);
        check_sck_toggling(3'b101);
        check_sck_period(3'b101);
        wait_for_idle();
        
        // Test 7: Prescaler value 6 (divide by 64)
        $display("Testing prescaler = 6 (divide by 64)");
        prescaller = 3'b110;
        test_data = 8'hAA;
        write_data(test_data);
        check_sck_toggling(3'b110);
        check_sck_period(3'b110);
        wait_for_idle();
        
        // Test 8: Prescaler value 7 (divide by 128)
        $display("Testing prescaler = 7 (divide by 128)");
        prescaller = 3'b111;
        test_data = 8'h55;
        write_data(test_data);
        check_sck_toggling(3'b111);
        check_sck_period(3'b111);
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
