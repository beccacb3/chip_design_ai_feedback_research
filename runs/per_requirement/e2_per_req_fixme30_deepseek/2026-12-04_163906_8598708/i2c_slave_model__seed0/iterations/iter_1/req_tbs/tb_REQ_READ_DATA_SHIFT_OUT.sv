`timescale 1ns/1ps

module tb_REQ_READ_DATA_SHIFT_OUT;
    // DUT signals
    reg scl = 1;
    wire sda;
    reg sda_drive = 1'bz;
    assign sda = sda_drive;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Testbench control
    reg [7:0] mem_data [0:3];
    reg [7:0] read_data;
    reg [7:0] expected_data;
    reg [7:0] mem_addr;
    reg [7:0] received_byte;
    reg [7:0] bit_count;
    reg [7:0] i;
    
    // I2C timing
    localparam HALF_PERIOD = 5;
    localparam BIT_PERIOD = 10;
    
    // Tasks
    task init_mem();
        begin
            for (i = 0; i < 4; i = i + 1) begin
                mem_data[i] = 8'hA0 + i;
            end
        end
    endtask
    
    task start_condition();
        begin
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task stop_condition();
        begin
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer j;
        begin
            for (j = 7; j >= 0; j = j - 1) begin
                sda_drive = data[j];
                #(HALF_PERIOD);
                scl = 1;
                #(HALF_PERIOD);
                scl = 0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    task read_byte(output [7:0] data);
        integer j;
        begin
            data = 0;
            sda_drive = 1'bz;
            for (j = 7; j >= 0; j = j - 1) begin
                #(HALF_PERIOD);
                scl = 1;
                #(HALF_PERIOD);
                data[j] = sda;
                scl = 0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    task send_ack();
        begin
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
            sda_drive = 1'bz;
        end
    endtask
    
    task read_ack();
        begin
            sda_drive = 1'bz;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected ACK from slave");
            end
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task read_nack();
        begin
            sda_drive = 1'bz;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            if (sda !== 1) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected NACK from slave");
            end
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task write_mem(input [7:0] addr, input [7:0] data);
        begin
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            read_ack();
            send_byte(addr);
            read_ack();
            send_byte(data);
            read_ack();
            stop_condition();
            mem_data[addr] = data;
        end
    endtask
    
    task read_mem(input [7:0] addr, output [7:0] data);
        begin
            // Set memory address via write command
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            read_ack();
            send_byte(addr);
            read_ack();
            stop_condition();
            
            // Read data
            start_condition();
            send_byte({7'b001_0000, 1'b1}); // Read address
            read_ack();
            read_byte(data);
            read_nack();
            stop_condition();
        end
    endtask
    
    // Test scenarios
    task test_read_data_shift();
        reg [7:0] data;
        begin
            $display("Testing read_data_shift scenario...");
            // Initialize memory
            write_mem(8'h00, 8'hA5);
            write_mem(8'h01, 8'h5A);
            
            // Read first byte
            read_mem(8'h00, data);
            if (data !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 0x00: expected 0xA5, got 0x%02h", data);
            end
            
            // Read second byte
            read_mem(8'h01, data);
            if (data !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 0x01: expected 0x5A, got 0x%02h", data);
            end
        end
    endtask
    
    task test_read_data_complete_valid();
        reg [7:0] data;
        begin
            $display("Testing read_data_complete_valid scenario...");
            // Write data to all memory locations
            for (i = 0; i < 4; i = i + 1) begin
                write_mem(i, 8'h10 + i);
            end
            
            // Read all bytes sequentially
            for (i = 0; i < 4; i = i + 1) begin
                read_mem(i, data);
                if (data !== (8'h10 + i)) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Sequential read mismatch at addr 0x%02h: expected 0x%02h, got 0x%02h", i, 8'h10+i, data);
                end
            end
        end
    endtask
    
    task test_read_data_complete_invalid();
        reg [7:0] data;
        begin
            $display("Testing read_data_complete_invalid scenario...");
            // Write data to memory
            write_mem(8'h00, 8'hDE);
            write_mem(8'h01, 8'hAD);
            write_mem(8'h02, 8'hBE);
            write_mem(8'h03, 8'hEF);
            
            // Read from valid address
            read_mem(8'h00, data);
            if (data !== 8'hDE) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 0x00: expected 0xDE, got 0x%02h", data);
            end
            
            // Read from invalid address (beyond 4-byte memory)
            read_mem(8'h04, data);
            // Should still return data but address is out of range
            // The spec says it acknowledges if address is within valid range
            // For invalid address, behavior is implementation-specific
            // We just verify the read completes without error
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_mem();
        scl = 0;
        sda_drive = 1'bz;
        #(BIT_PERIOD);
        
        // Run tests
        test_read_data_shift();
        test_read_data_complete_valid();
        test_read_data_complete_invalid();
        
        // All tests passed
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Test timeout");
    end

endmodule
