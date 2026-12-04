`timescale 1ns/1ps

module tb_REQ_GMA_ACK_STATE;
    // DUT signals
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    assign sda = sda_drive;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Testbench control
    integer errors = 0;
    logic [7:0] mem_addr;
    logic [7:0] write_data;
    
    // I2C timing
    localparam T_HALF = 5;
    
    // Tasks
    task i2c_start();
        begin
            sda_drive = 1'b1;
            #T_HALF;
            scl = 1;
            #T_HALF;
            sda_drive = 1'b0;
            #T_HALF;
            scl = 0;
            #T_HALF;
        end
    endtask
    
    task i2c_repeated_start();
        begin
            sda_drive = 1'b1;
            #T_HALF;
            scl = 1;
            #T_HALF;
            sda_drive = 1'b0;
            #T_HALF;
            scl = 0;
            #T_HALF;
        end
    endtask
    
    task i2c_stop();
        begin
            sda_drive = 1'b0;
            #T_HALF;
            scl = 1;
            #T_HALF;
            sda_drive = 1'b1;
            #T_HALF;
            scl = 0;
            #T_HALF;
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #T_HALF;
                scl = 1;
                #T_HALF;
                scl = 0;
                #T_HALF;
            end
        end
    endtask
    
    task send_ack();
        begin
            sda_drive = 1'b0;
            #T_HALF;
            scl = 1;
            #T_HALF;
            scl = 0;
            #T_HALF;
            sda_drive = 1'bz;
        end
    endtask
    
    task send_nack();
        begin
            sda_drive = 1'b1;
            #T_HALF;
            scl = 1;
            #T_HALF;
            scl = 0;
            #T_HALF;
            sda_drive = 1'bz;
        end
    endtask
    
    task read_ack(output logic ack);
        begin
            sda_drive = 1'bz;
            #T_HALF;
            scl = 1;
            #4;  // Increased delay for DUT to settle
            ack = sda;
            #(T_HALF-4);
            scl = 0;
            #T_HALF;
        end
    endtask
    
    task read_byte(output logic [7:0] data);
        integer i;
        begin
            sda_drive = 1'bz;
            for (i = 7; i >= 0; i--) begin
                #T_HALF;
                scl = 1;
                #4;  // Increased delay for DUT to settle
                data[i] = sda;
                #(T_HALF-4);
                scl = 0;
                #T_HALF;
            end
        end
    endtask
    
    // Test sequence
    initial begin
        logic ack;
        logic [7:0] read_data;
        
        // Initialize
        scl = 0;
        sda_drive = 1'bz;
        #100;
        
        // Test 1: Write operation - verify gma_ack state transition
        $display("Test 1: Write operation - checking gma_ack to data transition");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged");
        
        mem_addr = 8'h00;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged");
        
        // After gma_ack, DUT should be in data state and ready for data byte
        write_data = 8'hA5;
        send_byte(write_data); // Data byte
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data not acknowledged after gma_ack");
        
        i2c_stop();
        #50;
        
        // Test 2: Read operation - verify gma_ack state transition using repeated start
        $display("Test 2: Read operation - checking gma_ack to data transition");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (read test)");
        
        mem_addr = 8'h00;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged (read test)");
        
        // Use repeated start for read (no stop condition)
        i2c_repeated_start();
        send_byte({7'b001_0000, 1'b1}); // Address + read
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (read phase)");
        
        // Read data - DUT should be in data state after gma_ack
        read_byte(read_data);
        if (read_data !== 8'hA5) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read data mismatch: expected 0xA5, got 0x%02h", read_data);
        
        send_nack(); // Master NACK to end read
        i2c_stop();
        #50;
        
        // Test 3: Multiple bytes after gma_ack
        $display("Test 3: Multiple data bytes after gma_ack");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (multi-byte)");
        
        mem_addr = 8'h01;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged (multi-byte)");
        
        // Write multiple bytes
        write_data = 8'h11;
        send_byte(write_data);
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] First data byte not acknowledged");
        
        write_data = 8'h22;
        send_byte(write_data);
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Second data byte not acknowledged");
        
        write_data = 8'h33;
        send_byte(write_data);
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Third data byte not acknowledged");
        
        i2c_stop();
        #50;
        
        // Test 4: Verify data was written correctly using repeated start
        $display("Test 4: Verify written data via read");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (verify)");
        
        mem_addr = 8'h01;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged (verify)");
        
        // Use repeated start for read
        i2c_repeated_start();
        send_byte({7'b001_0000, 1'b1}); // Address + read
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (verify read)");
        
        read_byte(read_data);
        if (read_data !== 8'h11) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data[0] mismatch: expected 0x11, got 0x%02h", read_data);
        send_ack();
        
        read_byte(read_data);
        if (read_data !== 8'h22) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data[1] mismatch: expected 0x22, got 0x%02h", read_data);
        send_ack();
        
        read_byte(read_data);
        if (read_data !== 8'h33) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data[2] mismatch: expected 0x33, got 0x%02h", read_data);
        send_nack();
        
        i2c_stop();
        #50;
        
        // Test 5: Edge case - memory address 0xFF
        $display("Test 5: Memory address 0xFF");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (0xFF test)");
        
        mem_addr = 8'hFF;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address 0xFF not acknowledged");
        
        write_data = 8'h5A;
        send_byte(write_data); // Data byte
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data not acknowledged after 0xFF address");
        
        i2c_stop();
        #50;
        
        // Test 6: Verify 0xFF address write using repeated start
        $display("Test 6: Verify 0xFF address write");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (0xFF verify)");
        
        mem_addr = 8'hFF;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address 0xFF not acknowledged (verify)");
        
        // Use repeated start for read
        i2c_repeated_start();
        send_byte({7'b001_0000, 1'b1}); // Address + read
        read_ack(ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (0xFF verify read)");
        
        read_byte(read_data);
        if (read_data !== 8'h5A) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] 0xFF data mismatch: expected 0x5A, got 0x%02h", read_data);
        send_nack();
        
        i2c_stop();
        #50;
        
        // All tests passed
        $display("PASS: [REQ_GMA_ACK_STATE]");
        $finish;
    end

endmodule
